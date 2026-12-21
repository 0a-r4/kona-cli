--!strict

local Types = require("./Types")

type InferCustomField<TConfig> = Types.InferCustomField<TConfig>
type SchemaField<T> = Types.SchemaField<T>
type ValueType = Types.ValueType

export type StringSchemaFn =
	& ((config: { read variadic: true }) -> SchemaField<{ string }>)
	& ((config: { read repeatable: true, read required: true }) -> SchemaField<{ string }>)
	& ((config: { read repeatable: true, read default: { string } }) -> SchemaField<{ string }>)
	& ((config: { read repeatable: true }) -> SchemaField<{ string }?>)
	& ((config: { read required: true }) -> SchemaField<string>)
	& ((config: { read default: string }) -> SchemaField<string>)
	& ((config: { [string]: unknown }?) -> SchemaField<string?>)

export type NumberSchemaFn =
	& ((config: { read variadic: true }) -> SchemaField<{ number }>)
	& ((config: { read repeatable: true, read required: true }) -> SchemaField<{ number }>)
	& ((config: { read repeatable: true, read default: { number } }) -> SchemaField<{ number }>)
	& ((config: { read repeatable: true }) -> SchemaField<{ number }?>)
	& ((config: { read required: true }) -> SchemaField<number>)
	& ((config: { read default: number }) -> SchemaField<number>)
	& ((config: { [string]: unknown }?) -> SchemaField<number?>)

export type BooleanSchemaFn =
	& ((config: { read repeatable: true, read default: number }) -> SchemaField<number>)
	& ((config: { read repeatable: true, read required: true }) -> SchemaField<number>)
	& ((config: { read repeatable: true }) -> SchemaField<number?>)
	& ((config: { read required: true }) -> SchemaField<boolean>)
	& ((config: { read default: boolean }) -> SchemaField<boolean>)
	& ((config: { [string]: unknown }?) -> SchemaField<boolean?>)

export type ArraySchemaFn =
	& ((config: { read required: true }) -> SchemaField<{ string }>)
	& ((config: { read default: { string } }) -> SchemaField<{ string }>)
	& ((config: { [string]: unknown }?) -> SchemaField<{ string }?>)

local function buildField(valueType: ValueType, config: { [string]: unknown }?): { [string]: unknown }
	local out: { [string]: unknown } = {}
	if config ~= nil then
		for k, v in config do
			out[k] = v
		end
	end
	out.type = valueType
	return table.freeze(out)
end

local stringHelper: StringSchemaFn = (function(config: { [string]: unknown }?): unknown
	return buildField("string", config)
end :: unknown) :: StringSchemaFn

local numberHelper: NumberSchemaFn = (function(config: { [string]: unknown }?): unknown
	return buildField("number", config)
end :: unknown) :: NumberSchemaFn

local booleanHelper: BooleanSchemaFn = (function(config: { [string]: unknown }?): unknown
	return buildField("boolean", config)
end :: unknown) :: BooleanSchemaFn

local arrayHelper: ArraySchemaFn = (function(config: { [string]: unknown }?): unknown
	return buildField("array", config)
end :: unknown) :: ArraySchemaFn

local function customHelper<TConfig>(config: TConfig): SchemaField<InferCustomField<TConfig>>
	local field = buildField("custom", (config :: unknown) :: { [string]: unknown }?)
	return (field :: unknown) :: SchemaField<InferCustomField<TConfig>>
end

local Schema = {
	string = stringHelper,
	number = numberHelper,
	boolean = booleanHelper,
	array = arrayHelper,
	custom = customHelper,
}

return table.freeze(Schema)
