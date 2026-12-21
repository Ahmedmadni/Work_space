import { Graph, layout } from "@dagrejs/dagre";

import type { CanvasEdge, CanvasNode, CanvasViewport } from "@/types";

export type WorkflowLayout = "hierarchy" | "sequence";
type LayoutNode = Pick<CanvasNode, "id" | "width" | "height" | "x" | "y">;
type LayoutEdge = Pick<CanvasEdge, "source_node_id" | "target_node_id">;

export function arrangeWorkflow<T extends LayoutNode>(nodes: T[], edges: LayoutEdge[], mode: WorkflowLayout): T[] {
  if (nodes.length < 2) return nodes;
  const graph = new Graph().setGraph({
    rankdir: mode === "hierarchy" ? "TB" : "RL",
    nodesep: 48,
    ranksep: 84,
  });
  graph.setDefaultEdgeLabel(() => ({}));
  for (const node of nodes) graph.setNode(node.id, { width: node.width, height: node.height });
  for (const edge of edges) {
    const { source_node_id: source, target_node_id: target } = edge;
    if (source !== target && graph.hasNode(source) && graph.hasNode(target)) graph.setEdge(source, target);
  }
  // Unconnected steps still read as an ordered draft, without adding links to the board.
  if (!graph.edgeCount()) {
    for (const [index, node] of nodes.entries()) {
      const next = nodes[index + 1];
      if (next) graph.setEdge(node.id, next.id);
    }
  }
  layout(graph);
  return nodes.map((node) => {
    const position = graph.node(node.id);
    return { ...node, x: position.x - node.width / 2, y: position.y - node.height / 2 };
  });
}

export function canConnectWorkflow(edges: LayoutEdge[], source: string, target: string) {
  return source !== target && !edges.some((edge) => edge.source_node_id === source && edge.target_node_id === target);
}

export function frameWorkflow(nodes: LayoutNode[], points: { x: number; y: number }[], width: number, height: number): CanvasViewport {
  if (!nodes.length && !points.length) return { x: 0, y: 0, zoom: 1 };
  let left = Infinity, right = -Infinity, top = Infinity, bottom = -Infinity;
  for (const item of [...nodes, ...points]) {
    left = Math.min(left, item.x);
    right = Math.max(right, item.x + ("width" in item && typeof item.width === "number" ? item.width : 0));
    top = Math.min(top, item.y);
    bottom = Math.max(bottom, item.y + ("height" in item && typeof item.height === "number" ? item.height : 0));
  }
  const zoom = Math.max(0.06, Math.min(1, (width - 48) / Math.max(1, right - left), (height - 72) / Math.max(1, bottom - top)));
  return { zoom, x: width / 2 - ((left + right) / 2) * zoom, y: height / 2 - ((top + bottom) / 2) * zoom };
}

export function workflowConnector(source: LayoutNode, target: LayoutNode, offset = 0) {
  const sx = source.x + source.width / 2, sy = source.y + source.height / 2;
  const tx = target.x + target.width / 2, ty = target.y + target.height / 2;
  const dx = tx - sx, dy = ty - sy;
  const vertical = Math.abs(dy) >= Math.abs(dx);
  const sign = (vertical ? dy : dx) < 0 ? -1 : 1;
  const x1 = vertical ? sx + offset : sx + sign * source.width / 2;
  const y1 = vertical ? sy + sign * source.height / 2 : sy + offset;
  const x2 = vertical ? tx + offset : tx - sign * (target.width / 2 + 2);
  const y2 = vertical ? ty - sign * (target.height / 2 + 2) : ty + offset;
  const mx = (x1 + x2) / 2, my = (y1 + y2) / 2;
  const controls = vertical ? `${x1} ${my}, ${x2} ${my}` : `${mx} ${y1}, ${mx} ${y2}`;
  return { path: `M ${x1} ${y1} C ${controls}, ${x2} ${y2}`, x: mx, y: my };
}