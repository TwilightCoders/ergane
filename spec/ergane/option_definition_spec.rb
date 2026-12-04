# frozen_string_literal: true

RSpec.describe Ergane::OptionDefinition do
  describe "#boolean?" do
    it "is true when type is nil" do
      opt = Ergane::OptionDefinition.new(:verbose)
      expect(opt.boolean?).to be true
    end

    it "is true when type is TrueClass" do
      opt = Ergane::OptionDefinition.new(:verbose, TrueClass)
      expect(opt.boolean?).to be true
    end

    it "is false when type is String" do
      opt = Ergane::OptionDefinition.new(:env, String)
      expect(opt.boolean?).to be false
    end
  end

  describe "#default_value" do
    it "returns false for booleans without explicit default" do
      opt = Ergane::OptionDefinition.new(:verbose)
      expect(opt.default_value).to be false
    end

    it "returns the explicit default" do
      opt = Ergane::OptionDefinition.new(:env, String, default: "production")
      expect(opt.default_value).to eq("production")
    end

    it "returns nil for non-boolean without default" do
      opt = Ergane::OptionDefinition.new(:env, String)
      expect(opt.default_value).to be_nil
    end
  end

  describe "repeatable:" do
    it "is refused on a flag, which has no value to repeat" do
      expect { Ergane::OptionDefinition.new(:verbose, repeatable: true) }.to raise_error(ArgumentError, /verbose/)
    end

    it "says so in its help line instead of printing an empty default" do
      cmd = Class.new(Ergane::Command) do
        self.command_name = :launch
        option :env, String, description: "Set KEY=VALUE", repeatable: true
      end
      help = Ergane::HelpFormatter.new(cmd).format.gsub(/\e\[[\d;]*m/, "")

      expect(help).to include("Set KEY=VALUE (repeatable)")
      expect(help).not_to include("default: []")
    end
  end

  describe "#attach" do
    it "registers the option with an OptionParser" do
      opt = Ergane::OptionDefinition.new(:env, String, short: :e, description: "Environment")
      parser = OptionParser.new
      store = {}

      opt.attach(parser, store)
      parser.parse!(["--env", "staging"])

      expect(store[:env]).to eq("staging")
    end

    it "handles short flags" do
      opt = Ergane::OptionDefinition.new(:env, String, short: :e)
      parser = OptionParser.new
      store = {}

      opt.attach(parser, store)
      parser.parse!(["-e", "prod"])

      expect(store[:env]).to eq("prod")
    end

    it "handles boolean flags" do
      opt = Ergane::OptionDefinition.new(:verbose, short: :v)
      parser = OptionParser.new
      store = {}

      opt.attach(parser, store)
      parser.parse!(["--verbose"])

      expect(store[:verbose]).to be true
    end
  end
end
