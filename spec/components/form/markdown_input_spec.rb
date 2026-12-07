# frozen_string_literal: true

require 'spec_helper'

describe Form::MarkdownInput, type: :component do
  let(:short) { build(:'course_service/short', description_en: '**Description**') }
  let(:form) { ActionView::Helpers::FormBuilder.new(:short, short, vc_test_controller.view_context, {}) }

  let(:textarea) { page.find_field('Description en', type: 'textarea') }
  let(:editor) { page.find('[data-behavior="markdown-editor-wrapper"]') }
  let(:widget) { editor.find('[data-behavior="markdown-editor-widget"]') }

  before { render_inline(described_class.new(form, :description_en)) }

  it 'renders a labeled textarea with the saved description' do
    expect(page).to have_field('Description en', type: 'textarea', name: 'short[description_en]', with: '**Description**')
  end

  it 'provides the editor with the textarea and disables image uploads' do
    expect(editor).to have_css("textarea##{textarea[:id]}[data-behavior='markdown-form-input']")
    expect(widget['data-image-upload']).not_to eq('true')
  end

  it 'marks the editor busy and hides the loading placeholder from assistive technology' do
    expect(editor['aria-busy']).to eq('true')
    expect(widget).to have_css('[data-behavior="markdown-editor-loading"][aria-hidden="true"]')
  end

  it 'renders an accessible expand button for the textarea' do
    button = page.find_button(id: "#{textarea[:id]}-resize", type: 'button')
    expect(button['aria-label']).to eq('Expand editor')
  end

  it 'provides a target for the textarea validation message' do
    expect(page).to have_selector(:id, "#{textarea[:id]}-error", visible: :all)
  end
end
