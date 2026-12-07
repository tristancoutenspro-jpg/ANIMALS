# Light, auto-cropped versions of the uploaded photos (Active Storage variants).
# Phones upload 3-5 MB photos; the pages only need small WebP versions (~50-100 KB).
# crop: :attention = libvips "smart crop": keeps the most interesting area (faces,
# details, colors) instead of blindly keeping the center.
# Each version is computed once, on its first display, then stored and reused.
module PhotoSizes
  # name => [width, height] (2x the largest size it is displayed at, for sharp screens)
  SIZES = {
    thumb: [300, 300], # round avatars, small squares (pet tiles, vet avatars, profile)
    # pet photos shown in cards of several shapes: only made smaller, the browser
    # crops around the subject (PhotoFocus)
    large: [1200, 1200],
    portrait: [700, 500],  # vet cards on the clinic page
    cover: [1200, 675]     # clinic banners (16:9)
  }.freeze

  # Declares every size on a has_one_attached (unused sizes cost nothing: never generated)
  def self.define(attachable)
    SIZES.each do |name, (width, height)|
      resize = if name == :large # never cropped, see above
                 { resize_to_limit: [width, height] }
               else
                 { resize_to_fill: [width, height, { crop: :attention }] }
               end
      attachable.variant name, **resize, format: :webp, saver: { quality: 80, strip: true }
    end
  end

  # The size asked in the URL (?size=thumb), or nil for the original photo
  def self.from_param(value)
    SIZES.keys.find { |name| name.to_s == value.to_s }
  end
end
