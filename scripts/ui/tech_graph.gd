class_name TechGraph
extends Control
## 科技树画布：只负责画节点之间的前置连线，节点本身是子 Control。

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
		var color: Color = edge.get("color", Color(0.45, 0.4, 0.3, 0.6))
		var width: float = float(edge.get("width", 3.0))
		# 先画暗色外沿，再画亮色芯，像刻在纸上的墨线。
		draw_line(from, to, Color(color.r * 0.55, color.g * 0.55, color.b * 0.55, 0.9), width + 2.0)
		draw_line(from, to, color, width)
		# 终点小节点
		draw_circle(to, 4.0, color)
