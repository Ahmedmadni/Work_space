import { createFileRoute, Link } from "@tanstack/react-router";
import { Clock, Search } from "lucide-react";
import { useState } from "react";

import { BoardGrid, CardGridSkeleton, EmptyState, NoResults, PageHeader } from "@/components/app/shared";
import { Button } from "@/components/ui/button";
import { useBoards } from "@/hooks/use-boards";

export const Route = createFileRoute("/recent")({
  head: () => ({
    meta: [
      { title: "آخر اللوحات — ProjectFlow" },
      { name: "description", content: "اللوحات التي عُدّلت مؤخرًا." },
      { property: "og:title", content: "آخر اللوحات — ProjectFlow" },
      { property: "og:type", content: "website" },
      { property: "og:url", content: "https://pixel-perfect-showcase-7806.lovable.app/recent" },
      { name: "twitter:card", content: "summary_large_image" },
      { property: "og:description", content: "اللوحات التي عُدّلت مؤخرًا." },
    ],
    links: [
      { rel: "canonical", href: "https://pixel-perfect-showcase-7806.lovable.app/recent" },
    ],
  }),
  component: Recent,
});

function Recent() {
  const { data, isLoading } = useBoards({ sort: "opened" });
  const [q, setQ] = useState("");
  const term = q.trim().toLowerCase();
  const rows = (data ?? []).filter((b) => !term || b.name.toLowerCase().includes(term) || b.project_name.toLowerCase().includes(term));
  return (
    <>
      <PageHeader title="آخر اللوحات" description="مرتبة حسب آخر فتح أو تعديل." />
      <div className="relative mb-6 max-w-xs">
        <Search className="absolute start-3 top-1/2 h-4 w-4 -translate-y-1/2 text-muted-foreground" />
        <input aria-label="البحث في اللوحات" value={q} onChange={(e) => setQ(e.target.value)} placeholder="ابحث في اللوحات…" className="h-10 w-full rounded-xl border border-border bg-card ps-9 pe-3 text-sm outline-none focus:border-brand focus-visible:ring-2 focus-visible:ring-ring" />
      </div>
      {isLoading ? <CardGridSkeleton tall /> : !data?.length ? <EmptyState icon={Clock} title="لا لوحات حديثة" description="ستظهر هنا اللوحات التي تعمل عليها." action={<Button asChild><Link to="/projects">استعراض المشاريع</Link></Button>} /> : !rows.length ? <NoResults query={q} /> : <BoardGrid boards={rows} />}
    </>
  );
}
