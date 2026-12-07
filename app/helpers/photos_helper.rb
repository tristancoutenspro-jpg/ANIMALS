module PhotosHelper
  # URL of a photo in a given size (PhotoSizes: :thumb, :large, :portrait, :cover).
  # The blob id is in the URL (v=): a new photo gets a new URL, so browsers never
  # show the cached old one after a change.
  def photo_path_for(record, size: nil)
    return unless record.photo.attached?

    options = { v: record.photo.blob_id, size: size }.compact
    case record
    when Clinic then clinic_photo_path(record, options)
    when Vet then vet_photo_path(record, options)
    when Pet then pet_photo_path(record, options)
    when User then profile_photo_path(options) # only ever the signed-in user's own photo
    end
  end

  # Crops a photo around its subject in any card shape (PhotoFocus), e.g.
  # image_tag ..., style: photo_focus_style(pet)  =>  "object-position: 53% 31%"
  def photo_focus_style(record)
    x, y = PhotoFocus.of(record.photo)
    "object-position: #{x}% #{y}%"
  end

  # Vet portrait: the photo when there is one, the initials otherwise
  # (size :thumb for round avatars, :portrait for the big vet cards)
  def vet_avatar(vet, css_class:, size: :thumb)
    tag.span(class: class_names(css_class, "has-photo" => vet.photo.attached?)) do
      if vet.photo.attached?
        image_tag photo_path_for(vet, size: size), alt: "", loading: "lazy"
      else
        tag.span(vet.initials)
      end
    end
  end
end
