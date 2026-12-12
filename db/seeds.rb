require "csv"
require "set"

foods_path = Rails.root.join("db/data/foods.csv")
nutrients_path = Rails.root.join("db/data/food_nutrients.csv")

raise "食品CSVが見つかりません" unless File.exist?(foods_path)
raise "栄養素CSVが見つかりません" unless File.exist?(nutrients_path)

puts "食品CSVを読み込んでいます..."

foods = CSV.read(
  foods_path,
  headers: true,
  encoding: "bom|utf-8"
).map(&:to_h)

nutrients = CSV.read(
  nutrients_path,
  headers: true,
  encoding: "bom|utf-8"
).map(&:to_h)

raise "食品データが空です" if foods.empty?
raise "栄養素データが空です" if nutrients.empty?

food_codes = foods.map { |row| row["food_code"] }

if food_codes.uniq.length != food_codes.length
  raise "食品番号が重複しています"
end

food_code_set = food_codes.to_set

nutrient_keys = nutrients.map do |row|
  [ row["food_code"], row["nutrient_code"] ]
end

if nutrient_keys.uniq.length != nutrient_keys.length
  raise "栄養素の組み合わせが重複しています"
end

unknown_food_codes = nutrients.map { |row| row["food_code"] }.uniq - food_code_set.to_a

if unknown_food_codes.any?
  raise "食品CSVに存在しない食品番号があります: #{unknown_food_codes.first(10).join(', ')}"
end

nutrient_counts = nutrients.each_with_object(Hash.new(0)) do |row, counts|
  counts[row["food_code"]] += 1
end

expected_nutrients_per_food = nutrients.map { |row| row["nutrient_code"] }.uniq.length

invalid_foods = nutrient_counts.select do |_code, count|
  count != expected_nutrients_per_food
end

if invalid_foods.any?
  raise "食品ごとの栄養素数が一致しません: #{invalid_foods.first(10).inspect}"
end

puts "食品件数: #{foods.length}"
puts "栄養素レコード数: #{nutrients.length}"
puts "栄養素項目数: #{expected_nutrients_per_food}"

Food.transaction do
  puts "\n食品データを登録しています..."

  foods.each_slice(500) do |batch|
    Food.upsert_all(
      batch,
      update_only: %i[
        name
        energy_kcal_per_100g
        protein_g_per_100g
        fat_g_per_100g
        carbohydrate_g_per_100g
        data_source_version
      ],
      record_timestamps: true
    )
  end

  food_id_by_code = Food.where(food_code: food_codes).pluck(
    :food_code,
    :id
  ).to_h

  missing_codes = food_codes - food_id_by_code.keys

  raise "登録後に見つからない食品番号があります" if missing_codes.any?

  puts "栄養素データを登録しています..."

  nutrient_columns = %i[
    food_id
    nutrient_code
    nutrient_name
    amount_per_100g
    unit
    source_value
    value_status
  ]

  nutrients.each_slice(1000).with_index do |batch, index|
    records = batch.map do |row|
      {
        food_id: food_id_by_code.fetch(row["food_code"]),
        nutrient_code: row["nutrient_code"],
        nutrient_name: row["nutrient_name"],
        amount_per_100g: row["amount_per_100g"].presence,
        unit: row["unit"],
        source_value: row["source_value"],
        value_status: row["value_status"]
      }
    end

    FoodNutrient.upsert_all(
      records,
      update_only: %i[
        nutrient_name
        amount_per_100g
        unit
        source_value
        value_status
      ],
      record_timestamps: true
    )

    completed = [ ((index + 1) * 1000), nutrients.length ].min
    puts "#{completed} / #{nutrients.length} 件"
  end

  puts "\n食品データの登録が完了しました。"
end

puts "食品テーブル件数: #{Food.count}"
puts "栄養素テーブル件数: #{FoodNutrient.count}"
