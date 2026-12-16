--!strict

return {
	package = {
		name = "kona",
		version = "0.1.0",
		exports = {
			init = "init",
			Command = "core/Command",
			Parser = "core/Parser",
			Tokenizer = "core/Tokenizer",
			Validator = "core/Validator",
			Types = "core/Types",
			RuntimeAdapter = "adapters/RuntimeAdapter",
			MockAdapter = "adapters/MockAdapter",
			LuteAdapter = "adapters/LuteAdapter",
		},
		files = {
			"src/**/*.luau",
			"pkg.luau",
			".config.luau",
			"README.md",
			"LICENSE",
		},
	},
}
