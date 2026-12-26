class_name Fish
extends RefCounted
## 水裡的一條魚。x、y 是圖片左上角，y 不含上下浮動。

var kind: Dictionary
var x := 0.0
var y := 0.0
## 1 = 往右游，-1 = 往左游
var direction := 1
var speed := 0.0
var bob_time := 0.0
