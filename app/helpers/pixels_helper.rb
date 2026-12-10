module PixelsHelper
  def pixel_snippet(pixel)
    %(<script async src="#{request.base_url}/super-pixel.js" data-pixel-id="#{pixel.public_id}" data-endpoint="#{request.base_url}/api/pixel"></script>)
  end
end
