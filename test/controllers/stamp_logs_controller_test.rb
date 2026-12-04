require "test_helper"

class StampLogsControllerTest < ActionDispatch::IntegrationTest
  test "未ログイン時はチェックインできずトップ画面へリダイレクトされること" do
    assert_no_difference("StampLog.count") do
      post facility_stamp_log_url(facilities(:two))
    end

    assert_redirected_to root_url
    assert_not_nil flash[:alert]
  end

  test "ログイン時はスタンプ未獲得の施設にチェックインできスタンプが増えること" do
    post session_url, params: { name: users(:one).name }

    assert_difference("StampLog.count", 1) do
      post facility_stamp_log_url(facilities(:two))
    end

    assert_redirected_to facility_url(facilities(:two))
    assert_not_nil flash[:notice]

    created_log = StampLog.find_by!(user: users(:one), facility: facilities(:two))
    assert_not_nil created_log.visited_at

    follow_redirect!
    assert_match "ステータス：スタンプ獲得済み", response.body
  end

  test "スタンプ獲得済みの施設は重複登録されずアラート表示になること" do
    post session_url, params: { name: users(:one).name }

    assert_no_difference("StampLog.count") do
      post facility_stamp_log_url(facilities(:one))
    end

    assert_redirected_to facility_url(facilities(:one))
    assert_not_nil flash[:alert]
  end

  test "別ユーザーであれば他ユーザーがスタンプ獲得済みの施設にもチェックインできること" do
    post session_url, params: { name: users(:two).name }

    assert_difference("StampLog.count", 1) do
      post facility_stamp_log_url(facilities(:one))
    end

    assert_redirected_to facility_url(facilities(:one))
    assert_not_nil flash[:notice]
  end

  test "存在しない施設IDへのチェックインは404になること" do
    post session_url, params: { name: users(:one).name }

    assert_no_difference("StampLog.count") do
      post facility_stamp_log_url(facility_id: 999_999)
    end

    assert_response :not_found
  end
end
