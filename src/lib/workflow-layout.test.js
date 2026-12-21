import { expect, test } from "bun:test";
import { arrangeWorkflow, canConnectWorkflow, frameWorkflow, workflowConnector } from "./workflow-layout";

const node = (id, x = 0, y = 0) => ({ id, x, y, width: 200, height: 100, title: id });
const link = (source_node_id, target_node_id) => ({ source_node_id, target_node_id });

test("a hierarchy puts the parent above both branches without overlapping them", () => {
  const items = [node("هدف"), node("فرع أول"), node("فرع ثان")];
  const [parent, first, second] = arrangeWorkflow(items, [link("هدف", "فرع أول"), link("هدف", "فرع ثان")], "hierarchy");
  expect(parent.y + parent.height).toBeLessThan(first.y);
  expect(first.y).toBe(second.y);
  expect(Math.abs(first.x - second.x)).toBeGreaterThan(first.width);
  expect(first.title).toBe("فرع أول");
});

test("a sequence follows linked events from right to left, regardless of insertion order", () => {
  const [end, start, middle] = arrangeWorkflow([node("نهاية"), node("بداية"), node("وسط")], [link("بداية", "وسط"), link("وسط", "نهاية")], "sequence");
  expect(start.x).toBeGreaterThan(middle.x + middle.width);
  expect(middle.x).toBeGreaterThan(end.x + end.width);
  expect(end.y).toBe(start.y);
});

test("an unlinked draft can be arranged without adding connections", () => {
  const edges = [];
  const [first, second] = arrangeWorkflow([node("أول"), node("ثان")], edges, "sequence");
  expect(first.x).toBeGreaterThan(second.x + second.width);
  expect(edges).toHaveLength(0);
});

test("connections reject self links and duplicates but allow a reverse event", () => {
  const edges = [link("أ", "ب")];
  expect(canConnectWorkflow(edges, "أ", "أ")).toBe(false);
  expect(canConnectWorkflow(edges, "أ", "ب")).toBe(false);
  expect(canConnectWorkflow(edges, "ب", "أ")).toBe(true);
  const arranged = arrangeWorkflow([node("أ"), node("ب")], [...edges, link("ب", "أ")], "hierarchy");
  expect(Math.abs(arranged[0].y - arranged[1].y)).toBeGreaterThan(100);
});

test("an arrow reaches the visible edge of a leftward or downward target", () => {
  expect(workflowConnector(node("أ", 300), node("ب")).path).toMatch(/^M 300 50 .*202 50$/);
  expect(workflowConnector(node("أ"), node("ب", 0, 200)).path).toMatch(/^M 100 100 .*100 198$/);
});

test("fit keeps a wide sequence inside a 390px phone", () => {
  const { x, zoom } = frameWorkflow([node("أ"), node("ب", 600)], [], 390, 600);
  expect(x).toBeCloseTo(24);
  expect(x + 800 * zoom).toBeCloseTo(366);
});