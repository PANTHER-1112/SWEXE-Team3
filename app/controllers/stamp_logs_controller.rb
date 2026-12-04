class StampLogsController < ApplicationController
  before_action :require_login

  def create
    facility = Facility.find(params[:facility_id])
    stamp_log = current_user.stamp_logs.new(
      facility: facility,
      visited_at: Time.current
    )

    if stamp_log.save
      redirect_to facility_path(facility), notice: "#{facility.name}のスタンプを獲得しました！"
    else
      redirect_to facility_path(facility), alert: "この施設のスタンプは獲得済みです"
    end
  rescue ActiveRecord::RecordNotUnique
    redirect_to facility_path(facility), alert: "この施設のスタンプは獲得済みです"
  end
end
