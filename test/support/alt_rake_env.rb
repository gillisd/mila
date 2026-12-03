require "rake"

module Support
  class RakeEnv
    include rake_method_mixin

    METHOD_MAP = ::Rake.singleton_methods.inject({}) do |hash, rake_method_name|
      prock_method = begin
        ::Rake.singleton_method(rake_method_name).to_proc
      rescue StandardError
        nil
      end

      next(hash) if prock_method.nil?

      hash.merge(rake_method_name => prock_method)
    end

    rake_method_mixin = Module.new
    METHOD_MAP.each do |name, prock|
      rake_method_mixin.define_method(name, &prock)
    end

    #   @application ||= ::Rake::Application.new
    # base.attr_reader :env
    #   m.define_method :included do |b|

    # m.define_method :before_setup do
    #   @env.mkdir_p 'src'
    #   @env.mkdir_p 'dest'
    #   @env.start
    #
    # m.define_method :after_teardown do
    #   @env.stop
    # base.include mod
  end
end
