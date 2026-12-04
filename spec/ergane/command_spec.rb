# frozen_string_literal: true

RSpec.describe Ergane::Command do
  describe "class-level DSL" do
    let(:cmd_class) do
      Class.new(Ergane::Command) do
        self.command_name = :deploy
        description "Deploy the application"
        aliases :d, :dep
        option :env, String, short: :e, description: "Target environment"
        flag :force, short: :f, description: "Force deploy"
        argument :target, description: "Deploy target"
      end
    end

    it "stores the command name" do
      expect(cmd_class.command_name).to eq(:deploy)
    end

    it "stores the description" do
      expect(cmd_class.description).to eq("Deploy the application")
    end

    it "stores aliases" do
      expect(cmd_class.aliases).to eq([:d, :dep])
    end

    it "computes terms as command_name + aliases" do
      expect(cmd_class.terms).to eq([:deploy, :d, :dep])
    end

    it "stores option definitions" do
      expect(cmd_class.option_definitions).to have_key(:env)
      expect(cmd_class.option_definitions[:env].type).to eq(String)
    end

    it "stores flag definitions as boolean options" do
      expect(cmd_class.option_definitions).to have_key(:force)
      expect(cmd_class.option_definitions[:force].boolean?).to be true
    end

    it "stores argument definitions" do
      expect(cmd_class.argument_definitions.length).to eq(1)
      expect(cmd_class.argument_definitions.first.name).to eq(:target)
    end
  end

  describe "command_name derivation" do
    it "derives from class name" do
      klass = Class.new(Ergane::Command)
      # Anonymous classes don't have names, so derivation returns nil
      expect(klass.command_name).to be_nil
    end

    it "strips Command suffix" do
      # Simulate a named class by setting command_name explicitly
      klass = Class.new(Ergane::Command) { self.command_name = :deploy }
      expect(klass.command_name).to eq(:deploy)
    end
  end

  describe "option inheritance" do
    let(:parent) do
      Class.new(Ergane::Command) do
        self.command_name = :parent
        self.abstract_class = true
        flag :debug, short: :d, description: "Debug mode"
      end
    end

    let(:child) do
      Class.new(parent) do
        self.command_name = :child
        option :name, String, description: "Your name"
      end
    end

    it "inherits parent options" do
      expect(child.option_definitions).to have_key(:debug)
    end

    it "has its own options too" do
      expect(child.option_definitions).to have_key(:name)
    end

    it "does not modify the parent" do
      child # trigger creation
      expect(parent.option_definitions).not_to have_key(:name)
    end
  end

  describe "subcommand registration" do
    let(:parent) do
      Class.new(Ergane::Command) do
        self.command_name = :app
      end
    end

    it "auto-registers class-based subcommands" do
      sub = Class.new(parent) { self.command_name = :deploy }
      expect(parent.subcommands[:deploy]).to eq(sub)
    end

    it "does not register abstract subcommands" do
      Class.new(parent) do
        self.command_name = :base
        self.abstract_class = true
      end
      expect(parent.subcommands[:base]).to be_nil
    end
  end

  describe "block-based command DSL" do
    let(:parent) do
      Class.new(Ergane::Command) do
        self.command_name = :app

        command :status do
          description "Check status"
          flag :verbose, short: :v

          run { "status: ok" }
        end
      end
    end

    it "registers the block-based subcommand" do
      expect(parent.subcommands).to have_key(:status)
    end

    it "stores description from the block" do
      expect(parent.subcommands[:status].description).to eq("Check status")
    end

    it "stores options from the block" do
      expect(parent.subcommands[:status].option_definitions).to have_key(:verbose)
    end

    it "defines a run method from the block" do
      instance = parent.subcommands[:status].new
      expect(instance.run).to eq("status: ok")
    end
  end

  describe "instance behavior" do
    let(:cmd_class) do
      Class.new(Ergane::Command) do
        self.command_name = :greet
        option :name, String, short: :n, default: "world"

        define_method(:run) do |*args|
          "Hello #{options[:name]}!"
        end
      end
    end

    it "parses options from argv" do
      instance = cmd_class.new(["-n", "Dale"])
      expect(instance.options[:name]).to eq("Dale")
    end

    it "uses defaults when no option given" do
      instance = cmd_class.new([])
      expect(instance.options[:name]).to eq("world")
    end

    it "collects remaining args" do
      instance = cmd_class.new(["-n", "Dale", "extra", "args"])
      expect(instance.args).to eq(["extra", "args"])
    end

    # A flag given once per value, as `--env KEY=VALUE --env OTHER=x`. Without repeatable the
    # second occurrence silently replaced the first.
    describe "a repeatable option" do
      let(:cmd_class) do
        Class.new(Ergane::Command) do
          self.command_name = :launch
          option :env, String, short: :e, repeatable: true
          option :tag, String, repeatable: true, default: ["base"]
          define_method(:run) { |*| options }
        end
      end

      it "collects every occurrence, in order, short and long, and leaves the rest as arguments" do
        instance = cmd_class.new(["--env", "A=1", "name", "-e", "B=2", "--env=C=3"])
        expect(instance.options[:env]).to eq(["A=1", "B=2", "C=3"])
        expect(instance.args).to eq(["name"])
      end

      it "is an empty list when not given, never shared between instances" do
        first = cmd_class.new([])
        first.options[:env] << "leak"
        expect(cmd_class.new([]).options[:env]).to eq([])
      end

      it "replaces a default with the values given, rather than adding to it" do
        expect(cmd_class.new([]).options[:tag]).to eq(["base"])
        expect(cmd_class.new(["--tag", "x"]).options[:tag]).to eq(["x"])
      end
    end

    it "runs the command" do
      instance = cmd_class.new(["-n", "Dale"])
      expect(instance.run).to eq("Hello Dale!")
    end

    it "abbreviates paths via the shared registry" do
      instance = cmd_class.new([])
      expect(instance.abbreviate_path("#{File.expand_path('~')}/code")).to eq("~/code")
    end
  end

  describe "positional arguments" do
    it "passes args through when no arguments are declared" do
      klass = Class.new(Ergane::Command) do
        self.command_name = :echo
        define_method(:run) { |*a| a }
      end
      expect(klass.new(["a", "b"]).args).to eq(["a", "b"])
    end

    describe "required-ness derived from the run signature" do
      it "raises MissingArgument when a required run param is absent" do
        klass = Class.new(Ergane::Command) do
          self.command_name = :greet
          argument :name
          def run(name) = name
        end
        expect { klass.new([]) }.to raise_error(Ergane::MissingArgument, /<name>/)
      end

      it "treats an optional run param as optional" do
        klass = Class.new(Ergane::Command) do
          self.command_name = :greet
          argument :name
          def run(name = nil) = name
        end
        expect { klass.new([]) }.not_to raise_error
      end

      it "treats a splat run as all-optional" do
        klass = Class.new(Ergane::Command) do
          self.command_name = :greet
          argument :name
          def run(*a) = a
        end
        expect { klass.new([]) }.not_to raise_error
      end
    end

    describe "explicit required: overrides the signature" do
      it "required: false relaxes a required run param" do
        klass = Class.new(Ergane::Command) do
          self.command_name = :greet
          argument :name, required: false
          def run(name) = name
        end
        expect { klass.new([]) }.not_to raise_error
      end

      it "required: true enforces despite a splat run" do
        klass = Class.new(Ergane::Command) do
          self.command_name = :greet
          argument :name, required: true
          def run(*a) = a
        end
        expect { klass.new([]) }.to raise_error(Ergane::MissingArgument)
      end
    end

    it "accepts a present required argument" do
      klass = Class.new(Ergane::Command) do
        self.command_name = :greet
        argument :name
        def run(name) = name
      end
      expect(klass.new(["Dale"]).args).to eq(["Dale"])
    end

    it "applies the default for an absent optional argument" do
      klass = Class.new(Ergane::Command) do
        self.command_name = :greet
        argument :name, default: "world"
        def run(name = nil) = name
      end
      expect(klass.new([]).args).to eq(["world"])
    end

    it "coerces an Integer argument" do
      klass = Class.new(Ergane::Command) do
        self.command_name = :wait
        argument :seconds, Integer
        def run(seconds) = seconds
      end
      expect(klass.new(["5"]).args).to eq([5])
    end

    it "raises InvalidOption for an uncoercible value" do
      klass = Class.new(Ergane::Command) do
        self.command_name = :wait
        argument :seconds, Integer
        def run(seconds) = seconds
      end
      expect { klass.new(["abc"]) }.to raise_error(Ergane::InvalidOption, /seconds/)
    end

    it "passes extra positionals through after declared arguments" do
      klass = Class.new(Ergane::Command) do
        self.command_name = :cp
        argument :src
        argument :dest
        def run(src, dest, *rest) = [src, dest, *rest]
      end
      expect(klass.new(["a", "b", "c", "d"]).args).to eq(["a", "b", "c", "d"])
    end
  end

  # POSITIONALS ARE MATCHED BY INDEX, SO A DUPLICATE IS NOT A DUPLICATE -- IT IS A SHIFT.
  #
  # `option` has always been keyed by name; `argument` appended, so evaluating a command's
  # class body twice (a Zeitwerk reload, a `load` in a spec) doubled the list. [name, keys]
  # became [name, keys, name, keys], and index 2 -- a `required: true` argument -- could not
  # be filled by any two-word invocation. `input sess -abc` reported "Missing required
  # argument: <name>" with <name> right there. It read as an unreproducible flake because it
  # depended on whether anything had reloaded a command file first.
  describe "re-declaring an argument" do
    let(:klass) do
      Class.new(Ergane::Command) do
        self.command_name = :send
        argument :name, required: true
        argument :body, required: false
        def run(name = nil, body = nil, *rest) = [name, body, *rest]
      end
    end

    it "replaces in place rather than appending a second copy" do
      klass.argument :name, required: true
      klass.argument :body, required: false

      expect(klass.argument_definitions.map(&:name)).to eq(%i[name body])
    end

    it "keeps the declaration ORDER of the first appearance" do
      # Position is the whole meaning of a positional; a re-declaration must not move it.
      klass.argument :name, String, description: "revised"

      expect(klass.argument_definitions.map(&:name)).to eq(%i[name body])
      expect(klass.argument_definitions.first.description).to eq("revised")
    end

    it "still matches by index after a full re-evaluation of the class body" do
      2.times do
        klass.argument :name, required: true
        klass.argument :body, required: false
      end

      expect(klass.new(%w[sess hello]).args).to eq(%w[sess hello])
    end
  end

  # `--` ENDS OPTION PARSING; EVERYTHING AFTER IT IS LITERAL.
  #
  # This replaced a declared `argument ..., raw: true`. Dale, on seeing the test example:
  # *"What the fuck does `-abc` mean and why are we allowing pass through flags?"* -- and he
  # was right twice. `-abc` was a synthetic example standing in for nothing real, and a
  # per-argument declaration is the wrong shape regardless: it has to guess in advance which
  # arguments might someday receive dash-leading text, and it then exempts them FOREVER,
  # including from the typos the check exists to catch. `--` is stated per invocation by the
  # caller, who knows.
  describe "the -- separator" do
    let(:klass) do
      Class.new(Ergane::Command) do
        self.command_name = :send
        option :choose, String
        argument :name, required: true
        argument :body, required: false
        def run(name = nil, body = nil, *rest) = [name, body, *rest]
      end
    end

    it "marks the positionals after it literal" do
      cmd = klass.new(%w[sess -- -v])
      expect(cmd.literal_argument?(0)).to be(false)
      expect(cmd.literal_argument?(1)).to be(true)
    end

    it "does NOT leave -- occupying an argument slot" do
      # Positionals are matched by index, so a retained separator would shift every value
      # one place and land in <body>.
      expect(klass.new(%w[sess -- -v]).args).to eq(%w[sess -v])
    end

    it "marks nothing literal when it is absent" do
      cmd = klass.new(%w[sess hello])
      expect(cmd.literal_argument?(0)).to be(false)
      expect(cmd.literal_argument?(1)).to be(false)
    end

    it "still parses the options that came BEFORE it" do
      cmd = klass.new(%w[--choose pick sess -- -v])
      expect(cmd.options[:choose]).to eq("pick")
      expect(cmd.args).to eq(%w[sess -v])
    end

    it "passes a literal -- through as a value when given twice" do
      expect(klass.new(%w[sess -- --]).args).to eq(%w[sess --])
    end

    it "covers every positional from the separator onward, not just the next one" do
      cmd = klass.new(%w[sess -- -a -b -c])
      expect((1..3).map { |i| cmd.literal_argument?(i) }).to eq([true, true, true])
    end
  end
end
