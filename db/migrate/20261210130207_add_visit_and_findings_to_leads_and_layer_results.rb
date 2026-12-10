class AddVisitAndFindingsToLeadsAndLayerResults < ActiveRecord::Migration[8.0]
  def change
    add_reference :leads, :visit, foreign_key: true
    add_index :leads, [:pixel_id, :session_id], unique: true, where: "session_id IS NOT NULL"

    add_column :layer_results, :findings, :string, array: true, null: false, default: []
  end
end
