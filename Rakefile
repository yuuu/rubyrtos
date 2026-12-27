# frozen_string_literal: true

require 'bundler/setup'
require 'rake/clean'
require 'rubocop/rake_task'

CLEAN.include('build')

task default: :build

desc 'Check the Ruby code with RuboCop'
RuboCop::RakeTask.new(:lint)
