require "test_helper"

class LayersTest < ActiveSupport::TestCase
  test "every registered layer resolves to a class that reports its own name" do
    Layers::NAMES.each do |name|
      assert_equal name, Layers.for(name).new(leads(:acme_lead)).layer
    end
  end

  test "unknown layers are rejected" do
    assert_raises(ArgumentError) { Layers.for("fax_machine") }
  end
end
