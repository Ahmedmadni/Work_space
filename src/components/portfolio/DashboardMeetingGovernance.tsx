import { useLocation } from "@tanstack/react-router";
import { useEffect, useMemo, useRef, useState } from "react";

import { ExecutiveStrategyBoardPack } from "@/components/portfolio/ExecutiveStrategyBoardPack";
import { ExecutiveMeetingGovernanceCenter } from "@/components/portfolio/ExecutiveMeetingGovernanceCenter";
import { useProjects } from "@/hooks/use-projects";
import { useBoards } from "@/hooks/use-boards";
import { useProjectExecutionSummary } from "@/hooks/use-canvas";
import { usePortfolioActionCenter } from "@/hooks/use-action-center";
import { usePortfolioStrategy, useStrategyReviewData } from "@/hooks/use-strategy";
import { useCurrentUser } from "@/hooks/use-auth";
import { usePortfolioCollaborators } from "@/hooks/use-collaboration";
import { useStrategyRecoveryPlans } from "@/hooks/use-strategy-recovery";
import { useStrategyCalendar } from "@/hooks/use-strategy-calendar";
import { useExecutiveStrategyMeetings } from "@/hooks/use-executive-meetings";
import { EXECUTIVE_ACTION_SECTION } from "@/types/notifications";

export function DashboardMeetingGovernance() {
  const [hasOpened, setHasOpened] = useState(false);
  const disclosure = useRef<HTMLDetailsElement>(null);
  const location = useLocation();

  useEffect(() => {
    if (location.hash === EXECUTIVE_ACTION_SECTION && disclosure.current) {
      disclosure.current.open = true;
      setHasOpened(true);
    }
  }, [location]);

  return (
    <details
      id={EXECUTIVE_ACTION_SECTION}
      ref={disclosure}
      className="rounded-lg border border-border p-4"
      onToggle={(event) => {
        if (event.currentTarget.open) setHasOpened(true);
      }}
    >
      <summary className="cursor-pointer text-lg font-semibold focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring">
        حوكمة الاجتماعات
      </summary>
      {hasOpened && <MeetingGovernancePanels />}
    </details>
  );
}

function MeetingGovernancePanels() {
  const { user } = useCurrentUser();
  const projects = useProjects();
  const allBoards = useBoards();
  const allBoardIds = useMemo(
    () => allBoards.data?.map((board) => board.id) ?? [],
    [allBoards.data],
  );
  const projectIds = useMemo(
    () => projects.data?.map((project) => project.id) ?? [],
    [projects.data],
  );
  const execution = useProjectExecutionSummary(allBoardIds);
  const portfolioActions = usePortfolioActionCenter(projectIds);
  const portfolioStrategy = usePortfolioStrategy();
  const strategyReviews = useStrategyReviewData();
  const strategyRecovery = useStrategyRecoveryPlans();
  const portfolioCollaborators = usePortfolioCollaborators(projectIds);
  const strategyCalendar = useStrategyCalendar();
  const executiveMeetings = useExecutiveStrategyMeetings();

  return (
    <div className="mt-4 space-y-6">
      <ExecutiveStrategyBoardPack
        strategy={portfolioStrategy.data}
        reviewData={strategyReviews.data}
        recoveryData={strategyRecovery.data}
        calendarData={strategyCalendar.data}
        risks={portfolioActions.data?.risks ?? []}
        decisions={portfolioActions.data?.decisions ?? []}
        projects={projects.data ?? []}
        boards={allBoards.data ?? []}
        execution={execution.data}
        meetingData={executiveMeetings.data}
        isLoading={
          portfolioStrategy.isLoading ||
          strategyReviews.isLoading ||
          strategyRecovery.isLoading ||
          strategyCalendar.isLoading ||
          portfolioActions.isLoading ||
          projects.isLoading ||
          allBoards.isLoading ||
          execution.isLoading ||
          executiveMeetings.isLoading
        }
      />

      <ExecutiveMeetingGovernanceCenter
        meetingData={executiveMeetings.data}
        strategy={portfolioStrategy.data}
        reviewData={strategyReviews.data}
        actionCenter={portfolioActions.data}
        projects={projects.data ?? []}
        collaboratorsByProject={portfolioCollaborators.data ?? {}}
        currentUser={
          user
            ? {
                id: user.id,
                full_name: user.full_name,
                email: user.email,
              }
            : null
        }
        isLoading={
          executiveMeetings.isLoading ||
          portfolioStrategy.isLoading ||
          strategyReviews.isLoading ||
          portfolioActions.isLoading ||
          portfolioCollaborators.isLoading
        }
      />
    </div>
  );
}
