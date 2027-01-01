# frozen_string_literal: true

require "i18n/tasks"

RSpec.describe "I18n" do
  # One example so the missing and unused checks share the instance's source scan
  it "has no missing or unused keys, and normalized files", :aggregate_failures do
    i18n = I18n::Tasks::BaseTask.new

    missing_keys = i18n.missing_keys
    expect(missing_keys).to be_empty, <<~STR
      Missing #{missing_keys.leaves.count} i18n keys.\n
      Run `bin/rake prepare_translations' to add them.
    STR

    unused_keys = i18n.unused_keys
    expect(unused_keys).to be_empty, <<~STR
      #{unused_keys.leaves.count} unused i18n keys.\n
      Run `bin/rake prepare_translations' to remove them.
    STR

    non_normalized = i18n.non_normalized_paths
    expect(non_normalized).to be_empty, <<~STR
      The following files need to be normalized:
      #{non_normalized.map { |path| "  #{path}" }.join("\n")}\n
      Please run `bin/rake prepare_translations` to fix.
    STR
  end
end
