# frozen_string_literal: true

class Api::Custom::RichStatusesController < ApplicationController
  before_action -> { doorkeeper_authorize! :write, :'write:statuses' }
  before_action :require_user!
  def create
    return render json: { error: 'Missing lat or lng parameter' }, status: :unprocessable_entity unless params.key?(:lat) && params.key?(:lng)

    lat   = Float(params[:lat])
    lng   = Float(params[:lng])
    label = params[:label].presence || "(#{lat}, #{lng})"
    zoom  = Integer(params.fetch(:zoom, 18))

    media     = create_map_attachment(lat: lat, lng: lng, zoom: zoom, label: label)
    maps_link = "https://openstreetmap.org{lat}&mlon=#{lng}#map=#{zoom}/#{lat}/#{lng}"

    status_text = [
      params.fetch(:text, "I just checked into #{label} #loc #whereami @#{current_account.username}"),
      "📍 #{maps_link}"
    ].compact.join("\n\n")

    status = PostStatusService.new.call(
      current_account,
      text: status_text,
      media_ids: [media.id],
      visibility: params[:visibility] || 'direct',
      idempotency: request.headers['Idempotency-Key']
    )

    render json: status, serializer: REST::StatusSerializer
  rescue ArgumentError, TypeError
    render json: { error: 'Invalid lat, lng, or zoom parameter' }, status: :unprocessable_entity
  end
end
