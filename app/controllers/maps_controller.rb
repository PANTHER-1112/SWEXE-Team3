class MapsController < ApplicationController
  def show
    facilities = Facility.includes(:category).order(:id)
    @disaster_types = Category::DISASTER_TYPES
    @selected_disaster_type =
      params[:disaster_type].to_s.strip.presence || FacilityFilter::ALL_DISASTER_TYPES

    filtered_facilities = FacilityFilter.call(
      facilities: facilities,
      disaster_type: @selected_disaster_type
    )

    stamped_facility_ids =
      if logged_in?
        current_user.stamp_logs.pluck(:facility_id)
      else
        []
      end

    @map_pins = MapPinBuilder.new(
      facilities: filtered_facilities,
      stamped_facility_ids: stamped_facility_ids
    ).call
  end
end
