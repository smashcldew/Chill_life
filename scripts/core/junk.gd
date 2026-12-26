class_name Junk
extends RefCounted
## 水裡的一個垃圾。x、y 是中心位置，y 不含上下浮動。

## DRIFTING：漂流；PULLED：被吸向磁鐵；REELING：沿釣線往上拉
enum State { DRIFTING, PULLED, REELING }

var kind: Dictionary
var state := State.DRIFTING
var x := 0.0
var y := 0.0
## 1 = 往右漂，-1 = 往左漂
var direction := 1
var bob_time := 0.0
