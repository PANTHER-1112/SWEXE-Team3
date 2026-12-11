ActiveRecord::Base.transaction do
  categories_data = [
    { key: :earthquake, name: "指定緊急避難場所", disaster_type: "震災" },
    { key: :flood, name: "指定緊急避難場所", disaster_type: "風水害" },
    { key: :landslide, name: "砂防インフラ", disaster_type: "土砂" }
  ]

  categories = categories_data.each_with_object({}) do |attrs, hash|
    category = Category.find_or_initialize_by(disaster_type: attrs[:disaster_type])
    category.name = attrs[:name]
    category.save!
    hash[attrs[:key]] = category
  end

  facilities_data = [
    {
      name: "飯塚市役所",
      category: categories[:earthquake],
      description: "市役所は、まちの人たちのくらしを支える場所です。地震のときの避難先や、家族との連絡方法を話し合ってみよう。",
      address: "福岡県飯塚市新立岩5番5号",
      map_x: 43.79,
      map_y: 66.49
    },
    {
      name: "立岩交流センター",
      category: categories[:flood],
      description: "地域の人が集まる場所です。大雨が続いたら、家の近くの川や低い道にどんな危険があるか地図で調べてみよう。",
      address: "福岡県飯塚市新立岩8番13号",
      map_x: 38.31,
      map_y: 62.35
    },
    {
      name: "飯塚片島交流センター",
      category: categories[:flood],
      description: "地域での学びや交流に使われる場所です。川の水が増える前に、どこで情報を確かめるか考えてみよう。",
      address: "福岡県飯塚市本町20番地17",
      map_x: 22.27,
      map_y: 91.70
    },
    {
      name: "飯塚市総合体育館",
      category: categories[:earthquake],
      description: "ふだんはスポーツをする施設です。避難した人が体育館で過ごすとき、水や毛布など何が必要か考えてみよう。",
      address: "福岡県飯塚市鯰田1560番地5",
      map_x: 78.84,
      map_y: 38.70
    },
    {
      name: "鯰田交流センター",
      category: categories[:flood],
      description: "地域の人が集まる施設です。大雨の前に、避難先の開設情報をどこで確認できるか家族と調べてみよう。",
      address: "福岡県飯塚市鯰田1358番地1",
      map_x: 78.35,
      map_y: 6.80
    }
  ]

  facilities_data.each do |attrs|
    facility = Facility.find_or_initialize_by(name: attrs[:name])
    facility.assign_attributes(attrs.except(:name))
    facility.save!
  end

  # 旧仮施設（施設名と住所の組み合わせ）のみを対象とし、関連する仮スタンプ履歴ごと安全に削除する
  legacy_facilities = [
    { name: "第一小学校　耐震避難所", address: "山口県美祢市◯◯町A-1" },
    { name: "市民防災センター", address: "山口県美祢市◯◯町B-2" },
    { name: "中央給水拠点", address: "山口県美祢市◯✕町C-3" },
    { name: "排水ポンプ場", address: "山口県美祢市◯✕町D-4" },
    { name: "北山　砂防ダム", address: "山口県美祢市✕◯町E-5" },
    { name: "高台コミュニティセンター", address: "山口県美祢市✕◯町F-6" }
  ]
  legacy_facilities.each do |attrs|
    Facility.where(name: attrs[:name], address: attrs[:address]).destroy_all
  end
end

puts "Seed完了：Category=#{Category.count}件、Facility=#{Facility.count}件"
