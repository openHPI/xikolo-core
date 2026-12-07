# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Item::Create do
  subject(:create_item) { described_class.call(item:, content: video, section:) }

  let(:course) { create(:course) }
  let(:section) { create(:section, course:) }
  let(:item) { build(:item) }

  context 'with a video as the content' do
    let(:video) { create(:video) }
    let(:item) { build(:item) }

    context 'with valid item and a valid video' do
      before do
        item.content = nil
      end

      it 'saves the item' do
        expect { create_item }.to change(item, :persisted?).from(false).to(true)
      end

      it 'does not change the video' do
        expect { create_item }.not_to change(video, :reload)
      end

      it "sets the item's content_id and section_id" do
        expect { create_item }.to change(item, :content).from(nil).to(video).and change(item, :section_id).from(nil).to(section.id)
      end

      it 'creates the pinboard tags' do
        create_item
        expect(PinboardService::ImplicitTag.find_by(name: item.id, course_id: course.id))
          .to have_attributes(referenced_resource: 'Xikolo::Course::Item')
      end

      it 'reuses an existing discussion tag for the item' do
        item.id = generate(:item_id)
        tag = PinboardService::ImplicitTag.create!(
          name: item.id, course_id: course.id, referenced_resource: 'Xikolo::Course::Item'
        )

        expect(create_item).to be_persisted
        expect(PinboardService::ImplicitTag.find_by!(name: item.id, course_id: course.id)).to eq(tag)
      end
    end

    context 'with an invalid item' do
      before do
        item.content = nil
        allow(item).to receive(:save!).and_raise(Acfs::InvalidResource)
      end

      it 'handles the error gracefully' do
        expect { create_item }.not_to raise_error
      end

      it "sets the item's content_id and section_id" do
        expect { create_item }.to change(item, :content).from(nil).to(video).and change(item, :section_id).from(nil).to(section.id)
      end

      it 'does not save the item' do
        expect { create_item }.not_to change(item, :persisted?).from(false)
      end

      it 'destroys the video' do
        expect { create_item }.to change(video, :destroyed?).from(false).to(true)
      end

      it 'does not create the pinboard tags' do
        expect { create_item }.not_to change(PinboardService::ImplicitTag, :count)
      end
    end

    context 'with an invalid video' do # rubocop:disable RSpec/EmptyExampleGroup
      # This can never happen when having a video as the item's content
      # In ItemsController#create, the Video::Store operation is called before this operation
      # That's why, the video is either successfully persisted
      # Or it's operation returns an error and this operation never gets called
    end
  end
end
