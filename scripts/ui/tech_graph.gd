class_name TechGraph
extends Control
## 科技树画布：只负责画节点之间的前置连线，节点本身是子 Control。
## 边字段：from / to / color / width，可选 dashed（未打通）与 arrow（终点箭头）。

var edges: Array = []


func set_edges(value: Array) -> void:
	edges = value
	queue_redraw()


func _draw() -> void:
	for edge: Variant in edges:
		if not (edge is Dictionary):
			continue
		var from: Vector2 = edge.get("from", Vector2.ZERO)
		var to: Vector2 = edge.get("to", Vector2.ZERO)
		var color: Color = edge.get("color", Color(0.323, 0.404, 0.533, 0.6))
		var width: float = float(edge.get("width", 3.0))
		var dashed: bool = bool(edge.get("dashed", false))
		var arrow: bool = bool(edge.get("arrow", false))
		var dir := (to - from).normalized() if from.distance_to(to) > 0.01 else Vector2.RIGHT
		var line_end := to - dir * 9.0 if arrow else to
		if dashed:
			var length := from.distance_to(line_end)
			var t := 0.0
			while t < length:
				var seg_end := minf(t + 7.0, length)
				draw_line(from + dir * t, from + dir * seg_end, color, width)
				t += 12.0
		else:
			# 外沿光晕 + 亮色芯
			draw_line(from, line_end, Color(color.r, color.g, color.b, 0.22), width + 5.0)
			draw_line(from, line_end, color, width)
			draw_circle(from, width + 1.0, color)
		if arrow:
			var n := Vector2(-dir.y, dir.x)
			draw_colored_polygon(PackedVector2Array([to, to - dir * 11.0 + n * 6.0, to - dir * 11.0 - n * 6.0]), color)
		else:
			draw_circle(to, 4.0, color)
