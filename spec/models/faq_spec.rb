# frozen_string_literal: true

require 'spec_helper'

describe Faq, type: :model do
  let(:channel) { create(:'course_service/channel') }

  %i[question_de question_en answer_de answer_en].each do |attribute|
    it "requires #{attribute} even for an FAQ without a channel" do
      faq = build(:faq, channel: nil)
      faq.assign_attributes(attribute => nil)

      expect(faq).not_to be_valid
      expect(faq.errors.of_kind?(attribute, :blank)).to be true
    end
  end

  describe 'scopes' do
    let!(:channel_faq) { create(:faq, channel:) }

    it '.for_channel returns only the channel’s FAQs' do
      expect(Faq.for_channel(channel)).to contain_exactly(channel_faq)
    end
  end

  it 'destroys the channel’s FAQs when the channel is destroyed' do
    create(:'course_service/channel', faqs: [build(:faq, channel: nil), build(:faq, channel: nil)])

    channel = CourseService::Channel.first
    channel.destroy!

    expect(Faq.for_channel(channel)).to be_empty
  end
end
