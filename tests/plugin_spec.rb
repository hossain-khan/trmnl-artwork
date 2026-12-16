# frozen_string_literal: true

require 'json'

# This plugin's tests, run with `./bin/trmnlp test --report report`.
# Docs: https://github.com/usetrmnl/trmnlp/blob/main/docs/testing.md
RSpec.describe 'Daily Museum Artwork' do
  let(:sample_data) do
    JSON.parse(File.read(File.expand_path('../assets/demo/sample-data.json', __dir__)))
  end

  let(:mocks) do
    {
      %r{\Ahttps://artwork\.gohk\.xyz/api/v1/daily} => {
        json: sample_data
      }
    }
  end

  let(:custom_fields) do
    {
      'museum_source' => 'all',
      'layout_style' => 'gallery_split',
      'image_orientation' => 'any',
      'image_fit' => 'contain',
      'show_details' => 'true',
      'show_title_bar' => 'true'
    }
  end

  # Every view on TRMNL's devices (OG 1-bit/2-bit, X, landscape & portrait), dark mode,
  # API failures, select/boolean options, cut text, blank screens, leaked values, and transform limits.
  it_behaves_like 'a publishable recipe'

  context 'with sample artwork data' do
    %w[full half_horizontal half_vertical quadrant].each do |view|
      it "renders the #{view} view without overflow or problems" do
        screen = trmnl.render(view:, mocks:, custom_fields:)
        expect(screen).to have_text('Hokusai')
        expect(screen).to have_no_overflow
        expect(screen).to have_no_problems
      end
    end

    it 'renders cleanly at large text scale without overflow' do
      screen = trmnl.render(view: 'full', text_scale: 'large', mocks:, custom_fields:)
      expect(screen).to have_text('Hokusai')
      expect(screen).to have_no_overflow
      expect(screen).to have_no_problems
    end

    it 'hides curatorial details when show_details is disabled' do
      screen = trmnl.render(
        view: 'full',
        mocks:,
        custom_fields: custom_fields.merge('show_details' => 'false')
      )
      expect(screen).to have_text('Hokusai')
      expect(screen).not_to have_text('Color woodblock print')
      expect(screen).to have_no_overflow
    end

    it 'hides the bottom title bar when show_title_bar is disabled' do
      screen = trmnl.render(
        view: 'full',
        mocks:,
        custom_fields: custom_fields.merge('show_title_bar' => 'false')
      )
      expect(screen).to have_text('Hokusai')
      expect(screen).not_to have_text('The Cleveland Museum of Art')
      expect(screen).to have_no_overflow
    end

    context 'across all 3 gallery layout styles on OG and TRMNL X' do
      %w[gallery_split museum_placard minimalist].each do |style|
        %w[og_png v2].each do |device|
          %w[landscape portrait].each do |orientation|
            %w[full half_horizontal half_vertical quadrant].each do |view|
              it "renders #{style} on #{device} (#{orientation}, #{view})" do
                screen = trmnl.render(
                  view:,
                  device:,
                  orientation:,
                  variables: sample_data,
                  custom_fields: custom_fields.merge('layout_style' => style)
                )
                expect(screen).to have_ink
                expect(screen).to have_no_cut_text
                expect(screen).to have_no_overflow
                expect(screen).to have_no_problems
              end
            end
          end
        end
      end
    end
  end

  # Stress-test realistic data edge cases across devices, orientations, and all 4 views.
  # Output is parsed by `scripts/generate-layout-tests-md.js` to build `tests/LAYOUT_TESTS.md`.
  context 'data variation scenarios' do
    scenarios = [
      {
        id: 'empty',
        label: 'Empty / API unavailable state',
        payload: { 'imageUrl' => '', 'title' => '' },
        fields: {},
        expected_text: 'Unavailable'
      },
      {
        id: 'minimal',
        label: 'Minimal metadata (short title, no medium/culture)',
        payload: {
          'source' => 'met',
          'title' => 'Water Lilies',
          'artist' => 'Claude Monet',
          'date' => '1919',
          'medium' => '',
          'department' => '',
          'culture' => '',
          'museumName' => 'The Metropolitan Museum of Art',
          'imageUrl' => 'https://artwork.trmnl.us/api/v1/images/cma/543981'
        },
        fields: {},
        expected_text: 'Water Lilies'
      },
      {
        id: 'long_text',
        label: 'Very long museum title and artist string',
        payload: {
          'source' => 'cma',
          'title' => 'Poem by Minamoto no Muneyuki from the series One Hundred Poems by One Hundred Poets Explained by the Nurse',
          'artist' => 'Katsushika Hokusai (Japanese, 1760–1849)',
          'date' => '1835–36',
          'medium' => 'Color woodblock print; ink and color on handmade paper',
          'culture' => 'Japan, Edo period (1615–1868)',
          'museumName' => 'The Cleveland Museum of Art',
          'imageUrl' => 'https://artwork.trmnl.us/api/v1/images/cma/543981'
        },
        fields: {},
        expected_text: 'Hokusai'
      },
      {
        id: 'dense',
        label: 'Museum Placard layout with full metadata',
        payload: {
          'source' => 'vam',
          'title' => 'The Great Wave off Kanagawa',
          'artist' => 'Katsushika Hokusai',
          'date' => 'ca. 1831',
          'medium' => 'Polychrome woodblock print',
          'department' => 'Asian Department',
          'culture' => 'Japan, Edo period',
          'museumName' => 'Victoria and Albert Museum',
          'imageUrl' => 'https://artwork.trmnl.us/api/v1/images/cma/543981'
        },
        fields: { 'layout_style' => 'museum_placard', 'image_fit' => 'cover' },
        expected_text: 'Wave'
      },
      {
        id: 'toggled',
        label: 'Minimalist layout with details & title bar hidden',
        payload: {
          'source' => 'met',
          'title' => 'Sculpture of an Enthroned King',
          'artist' => 'Unknown Artist',
          'date' => 'ca. 1230–35',
          'medium' => 'Limestone',
          'museumName' => 'The Metropolitan Museum of Art',
          'imageUrl' => 'https://artwork.trmnl.us/api/v1/images/met/478561'
        },
        fields: { 'layout_style' => 'minimalist', 'show_details' => 'false', 'show_title_bar' => 'false' },
        expected_text: ''
      }
    ]

    targets = %w[og_png og_bwry v2 frame]

    scenarios.each do |scenario|
      context "[#{scenario[:id]}] #{scenario[:label]}" do
        targets.each do |device|
          %w[landscape portrait].each do |orientation|
            %w[full half_horizontal half_vertical quadrant].each do |view|
              it "renders on #{device} (#{orientation}, #{view})" do
                render_opts = {
                  view:,
                  device:,
                  orientation:,
                  variables: sample_data.merge(scenario[:payload]),
                  custom_fields: custom_fields.merge(scenario[:fields])
                }
                render_opts[:palette] = 'color-6a' if device == 'frame'
                screen = trmnl.render(**render_opts)
                expect(screen).to have_ink
                unless scenario[:expected_text].empty?
                  expect(screen.text.gsub(/\s+/, ' ')).to include(scenario[:expected_text])
                end
                expect(screen).to have_no_cut_text
                expect(screen).to have_no_overflow
                expect(screen).to have_no_problems
              end
            end
          end
        end
      end
    end
  end
end
