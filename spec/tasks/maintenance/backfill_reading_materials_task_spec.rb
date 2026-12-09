# frozen_string_literal: true

require 'spec_helper'

describe Maintenance::BackfillReadingMaterialsTask do
  subject(:task) { described_class.new }

  let(:video_uri) { 's3://xikolo-video/videos/abc123/reading_material.pdf' }
  let(:course_uri) { 's3://xikolo-public/courses/def456/rtfiles/xyz/reading_material.pdf' }
  let(:pdf_bytes) { 'PDF-CONTENT-123' }

  def upload_object(uri, content = pdf_bytes)
    parsed = URI.parse(uri)
    object = Xikolo::S3.resource.bucket(parsed.host).object(parsed.path[1..].to_s)
    object.put(body: content, content_type: 'application/pdf')
  end

  before do
    upload_object(video_uri)
    upload_object(course_uri)
  end

  describe '#collection' do
    it 'includes records that have a reading_material_uri but no attachment yet' do
      video = create(:video, reading_material_uri: video_uri)
      richtext = create(:richtext, reading_material_uri: course_uri)

      expect(task.collection).to include(video)
      expect(task.collection).to include(richtext)
    end

    it 'excludes records without a reading_material_uri' do
      video = create(:video, reading_material_uri: nil)
      expect(task.collection).not_to include(video)
    end

    it 'excludes records that are already attached' do
      video = create(:video, reading_material_uri: video_uri)
      task.process(video)

      expect(task.collection).not_to include(video)
    end
  end

  describe '#process' do
    context 'for a video' do
      let(:video) { create(:video, reading_material_uri: video_uri) }

      it 'downloads the object and uploads it to the default ActiveStorage service' do
        task.process(video)

        attachment = video.reading_materials.first
        expect(attachment).to be_present
        expect(attachment.blob.service_name).to eq 'test'
        expect(attachment.blob.filename).to eq 'reading_material.pdf'
        expect(attachment.blob.content_type).to eq 'application/pdf'
        expect(attachment.download).to eq pdf_bytes
      end

      it 'is idempotent' do
        task.process(video)
        expect { task.process(video) }.not_to change { video.reading_materials.count }.from(1)
      end
    end

    context 'for a richtext' do
      let(:richtext) { create(:richtext, reading_material_uri: course_uri) }

      it 'attaches a blob with the original file contents' do
        task.process(richtext)

        attachment = richtext.reading_materials.first
        expect(attachment).to be_present
        expect(attachment.blob.service_name).to eq 'test'
        expect(attachment.download).to eq pdf_bytes
      end
    end
  end
end
