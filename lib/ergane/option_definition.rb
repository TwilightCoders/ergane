# frozen_string_literal: true

module Ergane
  class OptionDefinition
    attr_reader :name, :type, :short, :description, :default, :required, :optional

    # +repeatable+ collects every occurrence of the option into an Array, in the order given
    # (`--env A=1 --env B=2`). Its default is a list, an empty one unless given, and values on
    # the command line replace the default rather than add to it. A flag has no value to repeat.
    def initialize(name, type = nil, short: nil, description: nil, default: nil, required: false, optional: false,
                   repeatable: false)
      @name = name.to_sym
      @type = type
      @short = short&.to_s
      @description = description
      @default = default
      @required = required
      @optional = optional
      @repeatable = repeatable
      raise ArgumentError, "option #{@name}: a flag cannot be repeatable; give it a type" if repeatable && boolean?
    end

    def repeatable? = @repeatable

    def boolean?
      type.nil? || type == TrueClass || type == FalseClass
    end

    def default_value
      return Array(default).dup if repeatable?

      boolean? ? (default.nil? ? false : default) : default
    end

    def long_flag
      flag = "--#{name.to_s.tr('_', '-')}"
      unless boolean?
        flag += optional ? "=[VALUE]" : "=VALUE"
      end
      flag
    end

    def short_flag
      "-#{short}" if short
    end

    def signature
      [("#{short_flag}," if short), long_flag].compact.join(" ")
    end

    def attach(parser, store)
      args = [short_flag, long_flag].compact
      args << type if type && !boolean?
      args << description if description

      return parser.on(*args) { |value| store[name] = value } unless repeatable?

      given = false
      parser.on(*args) do |value|
        store[name] = [] unless given
        given = true
        store[name] << value
      end
    end
  end
end
