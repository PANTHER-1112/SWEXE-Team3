class RalliesController < ApplicationController
  before_action :require_login

  def show
    @facilities = Facility.includes(:category).order(:id)
    @stamped_facility_ids = current_user.stamp_logs.pluck(:facility_id)
    @progress = StampProgressCalculator.call(
      facility_ids: @facilities.map(&:id),
      stamped_facility_ids: @stamped_facility_ids
    )
  end
end
