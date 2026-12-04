require "test_helper"

class RalliesControllerTest < ActionDispatch::IntegrationTest
  test "未ログイン時は進捗画面を表示できずトップ画面へリダイレクトされること" do
    get rally_url

    assert_redirected_to root_url
    assert_not_nil flash[:alert]
  end

  test "ログイン時は一部獲得済みの進捗と施設ごとの獲得状態が正しく表示されること" do
    post session_url, params: { name: users(:one).name }
    get rally_url

    assert_response :success
    assert_match "獲得数：1 / 2", response.body
    assert_match "残り 1 か所", response.body
    assert_match "達成率 50%", response.body
    assert_no_match "全施設のスタンプを獲得しました！", response.body

    assert_select "li", text: /#{Regexp.escape(facilities(:one).name)}.*スタンプ獲得済み/m, count: 1
    assert_select "li", text: /#{Regexp.escape(facilities(:two).name)}.*未獲得/m, count: 1
    assert_select "li", text: /#{Regexp.escape(facilities(:two).name)}.*スタンプ獲得済み/m, count: 0
  end

  test "全施設のスタンプを獲得済みの場合に達成率100%と全達成メッセージが表示されること" do
    StampLog.create!(
      user: users(:one),
      facility: facilities(:two),
      visited_at: Time.current
    )
    post session_url, params: { name: users(:one).name }
    get rally_url

    assert_response :success
    assert_match "獲得数：2 / 2", response.body
    assert_match "残り 0 か所", response.body
    assert_match "達成率 100%", response.body
    assert_match "全施設のスタンプを獲得しました！", response.body
  end

  test "スタンプ未獲得の新規ユーザーでも0件・達成率0%で正常に表示されること" do
    post session_url, params: { name: "新規テスト班" }
    get rally_url

    assert_response :success
    assert_match "獲得数：0 / 2", response.body
    assert_match "残り 2 か所", response.body
    assert_match "達成率 0%", response.body
  end
end
