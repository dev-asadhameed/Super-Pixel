(function () {
  "use strict";

  var script = document.currentScript || (function () {
    var scripts = document.getElementsByTagName("script");
    return scripts[scripts.length - 1];
  })();

  var CONFIG = {
    pixelId: script.getAttribute("data-pixel-id"),
    endpoint: (script.getAttribute("data-endpoint") || "").replace(/\/$/, "")
  };

  var listeners = [];

  function emit(evt) {
    listeners.forEach(function (listener) {
      try { listener(evt); } catch (e) {}
    });
  }

  function randomId() {
    if (window.crypto && crypto.randomUUID) return crypto.randomUUID();
    return Date.now().toString(36) + Math.random().toString(36).slice(2);
  }

  var SESSION, visitRecorded;

  function post(path, body) {
    return fetch(CONFIG.endpoint + path, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(body),
      keepalive: true
    })
      .then(function (response) {
        return response.json()
          .catch(function () { return {}; })
          .then(function (json) { return { ok: response.ok, body: json }; });
      })
      .catch(function () {
        return { ok: false, body: { error: "Network error" } };
      });
  }

  function startSession() {
    SESSION = {
      session_id: "sess_" + randomId(),
      pixel_id: CONFIG.pixelId,
      page_url: location.href,
      referrer: document.referrer || null,
      started_at: new Date().toISOString(),
      interactions: []
    };

    visitRecorded = post("/visit", {
      session_id: SESSION.session_id,
      pixel_id: SESSION.pixel_id,
      page_url: SESSION.page_url,
      referrer: SESSION.referrer,
      started_at: SESSION.started_at
    });

    emit({ type: "session_started", session: SESSION });
  }

  startSession();

  function subscribe(url, onFinished) {
    var source = new EventSource(url);

    function on(kind, handler) {
      source.addEventListener(kind, function (message) { handler(JSON.parse(message.data)); });
    }

    on("run_started", function (data) {
      emit({ type: "info", message: "Running " + data.layers.length + " layers · " + data.credits + " credits reserved" });
    });

    on("layer_result", function (data) {
      emit({ type: "layer_result", layer: data.layer, verdict: data.verdict, detail: data.detail });
    });

    ["final_verdict", "run_halted"].forEach(function (kind) {
      on(kind, function (data) {
        emit(Object.assign({ type: "final_verdict" }, data));
        source.close();
        onFinished();
      });
    });
  }

  function trackForm(form) {
    var fields = form.querySelectorAll("input, select, textarea");
    var submit = form.querySelector("[type=submit]");
    var state = "idle";

    function setState(next) {
      state = next;
      if (submit) submit.disabled = next !== "idle";
    }

    Array.prototype.forEach.call(fields, function (field) {
      ["focus", "blur", "change"].forEach(function (action) {
        field.addEventListener(action, function () {
          var interaction = { name: field.name || field.id || "(unnamed)", action: action, at: new Date().toISOString() };
          SESSION.interactions.push(interaction);
          emit({ type: "field", interaction: interaction });
        });
      });

      ["input", "change"].forEach(function (action) {
        field.addEventListener(action, function () {
          if (state !== "done") return;
          startSession();
          setState("idle");
        });
      });
    });

    form.addEventListener("submit", function (event) {
      if (form.hasAttribute("data-pixel-demo")) event.preventDefault();
      if (state !== "idle") return;
      setState("sending");

      var data = {};
      Array.prototype.forEach.call(fields, function (field) {
        if (!field.name) return;
        data[field.name] = field.type === "checkbox" ? (field.checked ? "on" : "") : field.value;
      });

      var lead = {
        session_id: SESSION.session_id,
        pixel_id: SESSION.pixel_id,
        submitted_at: new Date().toISOString(),
        form_dwell_ms: Date.now() - new Date(SESSION.started_at).getTime(),
        fields: data
      };

      emit({ type: "submitted", lead: lead });

      visitRecorded
        .then(function () { return post("/leads", lead); })
        .then(function (result) {
          if (result.ok && result.body.activity_url) {
            setState("verifying");
            emit({ type: "info", message: "Lead " + result.body.lead_id + " accepted by the pixel" });
            subscribe(result.body.activity_url, function () { setState("done"); });
          } else {
            setState("idle");
            emit({ type: "info", message: "Pixel error: " + [].concat(result.body.error || "request failed").join(", ") });
          }
        });
    });
  }

  window.SuperPixel = {
    config: CONFIG,
    get session() { return SESSION; },
    onActivity: function (listener) { listeners.push(listener); },
    attach: trackForm
  };

  function boot() {
    Array.prototype.forEach.call(document.querySelectorAll("form[data-pixel-form]"), trackForm);
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", boot);
  } else {
    boot();
  }
})();
