# frozen_string_literal: true

module Maintenance
  # Attaches the reading material previously stored in the `reading_material_uri`
  # column to the `reading_materials` ActiveStorage association.
  #
  # The object is downloaded from the bucket it currently lives in and uploaded
  # to the default ActiveStorage service, so reading materials no longer depend
  # on the legacy per-type S3 buckets.
  # The task is idempotent: a record is only processed while it still has a
  # `reading_material_uri` set and no attachments yet, so it can be safely
  # re-run or resumed.
  class BackfillReadingMaterialsTask < MaintenanceTasks::Task
    def collection
      videos = Video::Video
        .where.not(reading_material_uri: nil)
        .where.missing(:reading_materials_attachments)
      richtexts = CourseService::Richtext
        .where.not(reading_material_uri: nil)
        .where.missing(:reading_materials_attachments)

      videos.to_a + richtexts.to_a
    end

    def count
      collection.length
    end

    def process(record)
      uri = record.reading_material_uri
      return if uri.blank?

      attachments = record.reading_materials
      # A re-run after a partial failure may have attached the blob already.
      return if attachments.attached?

      object = Xikolo::S3.object(uri)
      blob = ActiveStorage::Blob.create_and_upload!(
        io: object.get.body,
        filename: File.basename(object.key),
        content_type: object.content_type.presence || 'application/pdf'
      )

      attachments.attach(blob)
    end
  end
end
