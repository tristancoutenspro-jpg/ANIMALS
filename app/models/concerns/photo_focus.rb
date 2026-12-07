# Where the subject of a photo is (a pet's head, a face...), as CSS percentages.
# Cards come in many shapes (tall homepage card, wide calendar strip...), so instead of
# one fixed crop the browser crops around this point: `object-position: 53% 31%`.
# Found once per photo with libvips' "attention" smart crop, then kept in the
# blob's metadata (no extra column, no migration).
module PhotoFocus
  CENTER = [50, 50].freeze

  # [x%, y%] of the photo's subject (center when it can't be found)
  def self.of(photo)
    return CENTER unless photo.attached?

    blob = photo.blob
    blob.metadata["focus"] || store(blob)
  end

  def self.store(blob)
    focus = find(blob)
    blob.update_columns(metadata: blob.metadata.merge("focus" => focus)) if blob.persisted?
    focus
  rescue StandardError, LoadError # libvips missing or unreadable image: keep the center
    CENTER
  end

  # Works on a small copy: fast, and precise enough for a focal point
  def self.find(blob)
    image = Vips::Image.thumbnail_buffer(blob.download, 400)
    box = [image.width, image.height].min / 2
    _crop, found = image.smartcrop(box, box, interesting: :attention, attention_x: true, attention_y: true)
    [(found["attention_x"] * 100.0 / image.width).round, (found["attention_y"] * 100.0 / image.height).round]
  end
end
