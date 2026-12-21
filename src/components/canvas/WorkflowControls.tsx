import { useState } from "react";
import { History, Link2, ListTree, Maximize, Pencil, Plus, Redo2, Route, Trash2, Undo2, ZoomIn, ZoomOut } from "lucide-react";

import { Button } from "@/components/ui/button";
import { Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle } from "@/components/ui/dialog";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Textarea } from "@/components/ui/textarea";
import type { WorkflowLayout } from "@/lib/workflow-layout";
import type { CanvasEdge, CanvasNode } from "@/types";

export type WorkflowSelection = { kind: "node"; item: CanvasNode } | { kind: "edge"; item: CanvasEdge };
type Editor = { kind: "new" } | WorkflowSelection;
export type WorkflowDraft = { title: string; description: string; kind: "task" | "milestone" };

export function WorkflowToolbar({ readOnly, connecting, canConnect, canArrange, layout, onLayout, onAdd, onConnect }: {
  readOnly: boolean; connecting: boolean; canConnect: boolean; canArrange: boolean;
  layout: WorkflowLayout | null; onLayout: (mode: WorkflowLayout) => void; onAdd: () => void; onConnect: () => void;
}) {
  if (readOnly) return <div className="border-b border-border px-3 py-2 text-xs text-muted-foreground">عرض فقط</div>;
  return (
    <div className="z-10 flex flex-wrap items-center gap-2 border-b border-border bg-background px-2 py-2 sm:px-4">
      <Button size="sm" onClick={onAdd}><Plus /> إضافة عنصر</Button>
      <Button size="sm" variant={connecting ? "secondary" : "outline"} aria-pressed={connecting} disabled={!canConnect} onClick={onConnect}><Link2 /> ربط</Button>
      <div role="group" aria-label="ترتيب الخطة" className="me-auto flex items-center gap-0.5 rounded-md border border-border p-0.5">
        <Button size="sm" variant={layout === "hierarchy" ? "secondary" : "ghost"} aria-pressed={layout === "hierarchy"} disabled={!canArrange} onClick={() => onLayout("hierarchy")} className="h-7 px-2"><ListTree /> هرمي</Button>
        <Button size="sm" variant={layout === "sequence" ? "secondary" : "ghost"} aria-pressed={layout === "sequence"} disabled={!canArrange} onClick={() => onLayout("sequence")} className="h-7 px-2"><Route /> تسلسلي</Button>
      </div>
    </div>
  );
}

export function WorkflowSelectionBar({ selection, source, connecting, onEdit, onDelete }: {
  selection: WorkflowSelection | null; source?: CanvasNode; connecting: boolean; onEdit: () => void; onDelete: () => void;
}) {
  if (connecting) return (
    <div role="status" className="pointer-events-none absolute inset-x-3 top-3 z-10 flex justify-center">
      <p className="max-w-full truncate rounded-md border border-brand/30 bg-popover px-3 py-2 text-sm text-foreground shadow-sm">
        {source ? `من «${source.title}» ← اختر العنصر التالي` : "اختر عنصر البداية"}
      </p>
    </div>
  );
  if (!selection) return null;
  return (
    <div className="absolute inset-x-2 top-2 z-10 flex justify-center" aria-label="العنصر المحدد">
      <div className="flex min-w-0 max-w-full items-center gap-1 rounded-md border border-border bg-popover p-1 shadow-sm">
        <span className="min-w-0 max-w-56 truncate px-2 text-sm">{selection.kind === "node" ? selection.item.title : selection.item.label || "رابط"}</span>
        <Button variant="ghost" size="icon" className="size-8 shrink-0" title="تعديل المحدد" aria-label="تعديل المحدد" onClick={onEdit}><Pencil /></Button>
        <Button variant="ghost" size="icon" className="size-8 shrink-0 text-danger" title="حذف المحدد" aria-label="حذف المحدد" onClick={onDelete}><Trash2 /></Button>
      </div>
    </div>
  );
}

export function WorkflowFooter({ readOnly, zoom, saveState, canUndo, canRedo, onUndo, onRedo, onFit, onZoom, onHistory, onRetry }: {
  readOnly: boolean; zoom: number; saveState: "saved" | "saving" | "error" | "conflict";
  canUndo: boolean; canRedo: boolean; onUndo: () => void; onRedo: () => void; onFit: () => void;
  onZoom: (factor: number) => void; onHistory: () => void; onRetry: () => void;
}) {
  return (
    <div className="z-10 flex flex-wrap items-center justify-between gap-x-2 border-t border-border bg-background px-2 py-1 sm:px-4">
      <div className="flex items-center gap-0.5" role="group" aria-label="عرض الخطة">
        <Button variant="ghost" size="icon" className="size-8" aria-label="ملاءمة الخطة" title="ملاءمة الخطة" onClick={onFit}><Maximize /></Button>
        <Button variant="ghost" size="icon" className="size-8" aria-label="تصغير" title="تصغير" onClick={() => onZoom(0.8)}><ZoomOut /></Button>
        <span className="w-9 text-center text-xs tabular-nums text-muted-foreground" dir="ltr">{Math.round(zoom * 100)}%</span>
        <Button variant="ghost" size="icon" className="size-8" aria-label="تكبير" title="تكبير" onClick={() => onZoom(1.25)}><ZoomIn /></Button>
      </div>
      {!readOnly && <div className="flex items-center gap-0.5" role="group" aria-label="حفظ الخطة">
        <span role="status" className="px-1 text-xs text-muted-foreground">{{ saved: "محفوظ", saving: "يحفظ…", error: "تعذر الحفظ", conflict: "تعارض" }[saveState]}</span>
        {saveState === "error" && <Button variant="ghost" size="sm" onClick={onRetry}>إعادة المحاولة</Button>}
        <Button variant="ghost" size="icon" className="size-8" aria-label="تراجع" title="تراجع" disabled={!canUndo} onClick={onUndo}><Undo2 /></Button>
        <Button variant="ghost" size="icon" className="size-8" aria-label="إعادة" title="إعادة" disabled={!canRedo} onClick={onRedo}><Redo2 /></Button>
        <Button variant="ghost" size="icon" className="size-8" aria-label="سجل الإصدارات" title="سجل الإصدارات" onClick={onHistory}><History /></Button>
      </div>}
    </div>
  );
}

export function WorkflowEditor({ editor, onClose, onSave }: { editor: Editor; onClose: () => void; onSave: (draft: WorkflowDraft) => void }) {
  const [title, setTitle] = useState(editor.kind === "node" ? editor.item.title : editor.kind === "edge" ? editor.item.label ?? "" : "");
  const [description, setDescription] = useState(editor.kind === "node" ? editor.item.description ?? "" : "");
  const [kind, setKind] = useState<WorkflowDraft["kind"]>(editor.kind === "node" && editor.item.kind === "milestone" ? "milestone" : "task");
  const isEdge = editor.kind === "edge";
  return (
    <Dialog open onOpenChange={(open) => { if (!open) onClose(); }}>
      <DialogContent className="max-w-sm">
        <DialogHeader>
          <DialogTitle>{editor.kind === "new" ? "إضافة عنصر" : isEdge ? "تعديل الرابط" : "تعديل العنصر"}</DialogTitle>
          <DialogDescription className="sr-only">{isEdge ? "اسم الرابط" : "عنوان العنصر وتفاصيله"}</DialogDescription>
        </DialogHeader>
        <form className="space-y-4" onSubmit={(event) => {
          event.preventDefault();
          if (isEdge || title.trim()) onSave({ title: title.trim(), description: description.trim(), kind });
        }}>
          {editor.kind === "new" && <div role="group" aria-label="نوع العنصر" className="grid grid-cols-2 gap-1 rounded-md border border-border p-1">
            <Button type="button" variant={kind === "task" ? "secondary" : "ghost"} aria-pressed={kind === "task"} onClick={() => setKind("task")}>خطوة</Button>
            <Button type="button" variant={kind === "milestone" ? "secondary" : "ghost"} aria-pressed={kind === "milestone"} onClick={() => setKind("milestone")}>حدث</Button>
          </div>}
          <div className="space-y-2">
            <Label htmlFor="workflow-title">{isEdge ? "اسم الرابط (اختياري)" : "العنوان"}</Label>
            <Input id="workflow-title" autoFocus value={title} onChange={(event) => setTitle(event.target.value)} maxLength={isEdge ? 120 : 180} />
          </div>
          {!isEdge && <div className="space-y-2">
            <Label htmlFor="workflow-description">التفاصيل (اختيارية)</Label>
            <Textarea id="workflow-description" value={description} onChange={(event) => setDescription(event.target.value)} rows={3} maxLength={1000} />
          </div>}
          <DialogFooter><Button type="submit" disabled={!isEdge && !title.trim()}>{editor.kind === "new" ? "إضافة" : "حفظ"}</Button></DialogFooter>
        </form>
      </DialogContent>
    </Dialog>
  );
}