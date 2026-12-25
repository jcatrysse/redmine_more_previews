# frozen_string_literal: true

# Redmine - project management software
# Copyright (C) 2006-2022  Jean-Philippe Lang
#
# This program is free software; you can redistribute it and/or
# modify it under the terms of the GNU General Public License
# as published by the Free Software Foundation; either version 2
# of the License, or (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program; if not, write to the Free Software
# Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston, MA  02110-1301, USA.

require File.expand_path('../test_helper', __dir__)
require 'open3'

# Development reloads the application on a changed file. The test environment cannot,
# so a process of its own does it, with this plugin as the only one.
class MorePreviewsReloadTest < ActiveSupport::TestCase
  SCRIPT = <<-'RUBY'
    require 'tmpdir'
    require './config/application'
    Dir.mktmpdir do |plugins|
      ARGV.each { |plugin| FileUtils.cp_r(plugin, File.join(plugins, File.basename(plugin))) }
      Rails.application.config.redmine_plugins_directory = plugins
      Rails.application.class.initializer(:reload_in_test, after: :load_environment_config) do |app|
        app.config.enable_reloading = true
      end
      Rails.application.initialize!

      patched = %w[Attachment Repository AttachmentsController RepositoriesController AdminController
                   ApplicationHelper]
      converters = %w[Cliff Libre Maggie Mark NilText Pass Peek Teddie Vince Zippy]
      state = lambda do
        patched.map { |name| [name, name.constantize.ancestors.map(&:to_s).grep(/RedmineMorePreviews/).sort] } +
          [Redmine::Hook.listeners.map { |l| l.class.name }.grep(/RedmineMorePreviews/).sort,
           Redmine::Hook.listeners.map { |l| l.class.name }.grep(/CliffLib/).sort,
           converters.map { |name| name.constantize < RedmineMorePreviews::Conversion },
           [].respond_to?(:to_html)]
      end
      started = state.call
      abort "not patched: #{started}" if started.first.last.empty?
      3.times do |i|
        Rails.application.reloader.reload!
        abort "reload #{i + 1}: #{state.call - started} instead of #{started - state.call}" unless state.call == started
      end
      puts 'reloaded'
    end
  RUBY

  def test_a_reload_leaves_the_plugin_as_it_was_after_the_start
    output, status = Open3.capture2e({ 'RUBYOPT' => '-W0' }, RbConfig.ruby, '-', File.expand_path('../..', __dir__),
                                     stdin_data: SCRIPT, chdir: Rails.root.to_s)
    assert status.success? && output.end_with?("reloaded\n"), output.lines.first(12).join
  end
end
