import { NextResponse } from "next/server";
import {
  deleteScheduledJob,
  patchScheduledJob,
  ScheduledJobValidationError,
} from "@/lib/scheduled-jobs";

export const runtime = "nodejs";

type RouteContext = { params: Promise<{ id: string }> };

export async function PATCH(req: Request, { params }: RouteContext) {
  const { id } = await params;
  try {
    const body = await req.json();
    const job = await patchScheduledJob(id, body);
    return job
      ? NextResponse.json(job)
      : NextResponse.json({ error: "Not found" }, { status: 404 });
  } catch (error) {
    const isLockConflict = error instanceof Error && (/lock timeout/i.test(error.message) || /stale.*lock/i.test(error.message));
    const isValidationError = error instanceof ScheduledJobValidationError || error instanceof SyntaxError;
    const status = isValidationError ? 400 : isLockConflict ? 409 : 500;
    return NextResponse.json({ error: status === 500 ? "Could not update scheduled job." : error instanceof Error ? error.message : "Invalid update" }, { status });
  }
}

export async function DELETE(_req: Request, { params }: RouteContext) {
  const { id } = await params;
  try {
    const job = await deleteScheduledJob(id);
    return job ? NextResponse.json(job) : NextResponse.json({ error: "Not found" }, { status: 404 });
  } catch (error) {
    const isLockConflict = error instanceof Error && (/lock timeout/i.test(error.message) || /stale.*lock/i.test(error.message));
    const status = isLockConflict ? 409 : 500;
    return NextResponse.json({ error: status === 409 ? "Scheduled jobs are busy; try again." : "Could not delete scheduled job." }, { status });
  }
}
