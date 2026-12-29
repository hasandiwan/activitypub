# frozen_string_literal: true

class Api::Custom::RichStatusesController < ApplicationController
  before_action -> { doorkeeper_authorize! :write, :'write:statuses' }
  before_action :require_user!
  def create
    if [:lat, :lnt].all?(params) then
      lat   = Float(params.require(:lat))
      lng   = Float(params.require(:lng))
      label = params[:label].presence || "(#{lat}, #{lng})"
      zoom  = Integer(params.fetch(:zoom, 15))

      media = create_map_attachment(lat: lat, lng: lng, zoom: zoom, label: label)
      maps_link = "https://tile.openstreetmap.org/#{zoom}/#{lat}/#{lng}"

      status_text = [
        params.fetch(:text, "I just checked into #{label} #loc #whereami @#{current_account.username}"),
        "📍\n#{maps_link}"
      ].compact.join("\n\n")

      status = PostStatusService.new.call(
        current_account,
        text: status_text,
        media_ids: [media.id],
        visibility: params[:visibility] || 'direct',
        idempotency: request.headers['Idempotency-Key']
      )

      render json: status, serializer: REST::StatusSerializer
    end
  end
end
