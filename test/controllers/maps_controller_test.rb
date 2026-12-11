require "test_helper"

class MapsControllerTest < ActionDispatch::IntegrationTest
  test "未ログインでも防災マップが表示され全施設ピンが描画されること" do
    get map_url

    assert_response :success
    assert_select "a.hazard-map-pin", count: 2
    assert_select "a.hazard-map-pin-earned", count: 0
    assert_select ".hazard-map-facilities li", count: 2
    assert_no_match "スタンプ獲得済み", response.body
  end

  test "ログイン時は獲得済み施設のピンと一覧に獲得済み表示が反映されること" do
    post session_url, params: { name: users(:one).name }
    get map_url

    assert_response :success
    assert_select "a.hazard-map-pin", count: 2
    assert_select "a.hazard-map-pin-earned", count: 1
    assert_select "a.hazard-map-pin-earned[aria-label=?]", "#{facilities(:one).name}（スタンプ獲得済み）", count: 1
    assert_select ".hazard-map-facilities li", text: /#{Regexp.escape(facilities(:one).name)}.*スタンプ獲得済み/m, count: 1
    assert_select ".hazard-map-facilities li", text: /#{Regexp.escape(facilities(:two).name)}.*スタンプ獲得済み/m, count: 0
  end

  test "災害種別パラメータで施設とピンが絞り込まれること" do
    get map_url, params: { disaster_type: "震災" }

    assert_response :success
    assert_select "select[name='disaster_type'] option[selected][value='震災']", count: 1
    assert_select "a.hazard-map-pin", count: 1
    assert_select ".hazard-map-facilities li", text: /#{Regexp.escape(facilities(:one).name)}/, count: 1
    assert_select ".hazard-map-facilities li", text: /#{Regexp.escape(facilities(:two).name)}/, count: 0
  end

  test "該当施設がない災害種別では0件メッセージが表示されること" do
    get map_url, params: { disaster_type: "土砂" }

    assert_response :success
    assert_select "a.hazard-map-pin", count: 0
    assert_select ".hazard-map-facilities", count: 0
    assert_match "この災害種別に当てはまる施設はありません。", response.body
  end

  test "disaster_typeがすべての場合は全施設が表示されること" do
    get map_url, params: { disaster_type: "すべて" }

    assert_response :success
    assert_select "select[name='disaster_type'] option[selected][value='すべて']", count: 1
    assert_select "a.hazard-map-pin", count: 2
  end
end
