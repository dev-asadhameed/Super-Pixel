class AddFixtureRefToLeads < ActiveRecord::Migration[8.0]
  def change
    add_column :leads, :fixture_ref, :string
  end
end
