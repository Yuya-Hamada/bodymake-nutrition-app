class ChangeFoodMacroColumnsToNullable < ActiveRecord::Migration[8.1]
  def change
    change_column_null :foods, :protein_g_per_100g, true
    change_column_null :foods, :fat_g_per_100g, true
    change_column_null :foods, :carbohydrate_g_per_100g, true
  end
end
