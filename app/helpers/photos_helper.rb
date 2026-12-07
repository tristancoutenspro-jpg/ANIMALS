module PhotosHelper
  # Photo URL with the blob id in it: a new photo gets a new URL,
  # so browsers never show the cached old one after a change.
  def photo_path_for(record)
    return unless record.photo.attached?

    version = { v: record.photo.blob_id }
    case record
    when Clinic then clinic_photo_path(record, version)
    when Vet then vet_photo_path(record, version)
    end
  end

  # Round vet portrait: the photo when there is one, the initials otherwise
  def vet_avatar(vet, css_class:)
    tag.span(class: class_names(css_class, "has-photo" => vet.photo.attached?)) do
      if vet.photo.attached?
        image_tag photo_path_for(vet), alt: "", loading: "lazy"
      else
        tag.span(vet.initials)
      end
    end
  end
end
