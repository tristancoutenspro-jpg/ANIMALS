# Streams a photo (Active Storage routes are disabled in this app).
# With ?size=thumb|large|portrait|cover it sends the light auto-cropped version
# (PhotoSizes); if that version can't be made (libvips missing, unreadable image)
# it falls back to the original instead of breaking the page.
module SendsPhotos
  extend ActiveSupport::Concern

  private

  # Photo URLs carry the blob id (?v=): a new photo gets a new URL, so a versioned URL is
  # cached for a year (privately: pet and profile photos must not sit in shared caches)
  def send_photo(photo)
    expires_in 1.year if params[:v].present?
    size = PhotoSizes.from_param(params[:size])
    data = size && photo_variant_data(photo, size)
    return send_data(data, type: "image/webp", disposition: "inline", filename: "#{size}.webp") if data

    send_data photo.blob.download,
              filename: photo.blob.filename.to_s,
              type: photo.blob.content_type || "application/octet-stream",
              disposition: "inline"
  end

  def photo_variant_data(photo, size)
    photo.variant(size).processed.download
  rescue StandardError, LoadError => e # LoadError: libvips not installed
    Rails.logger.warn("Photo variant #{size} failed for blob #{photo.blob_id}: #{e.class}: #{e.message}")
    nil
  end
end
