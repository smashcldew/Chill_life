class_name SaveReader
extends RefCounted
## 從存檔取值。存檔可能被改過，型別不對或超出範圍時用安全的值代替。

const MAX_COUNT := 999999999
const MAX_LEVEL := 9999


static func number(data: Dictionary, key: String, minimum: float, maximum: float) -> float:
	var value: Variant = data.get(key)
	if not (value is float or value is int) or is_nan(value):
		return minimum
	return clampf(value, minimum, maximum)


static func integer(data: Dictionary, key: String, minimum: int, maximum: int) -> int:
	return int(number(data, key, minimum, maximum))


static func dictionary(data: Dictionary, key: String) -> Dictionary:
	var value: Variant = data.get(key)
	return value if value is Dictionary else {}


## 只留下文字，並去掉重複的。
static func strings(data: Dictionary, key: String) -> Array[String]:
	var result: Array[String] = []
	var value: Variant = data.get(key)
	if value is Array:
		for item: Variant in value:
			if item is String and item not in result:
				result.append(item)
	return result
