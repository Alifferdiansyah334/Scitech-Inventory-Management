import { NextResponse } from "next/server";
import { apiError } from "@/lib/backend/http";
import { listCategories, upsertCategory } from "@/lib/actions/categories";
import { requireAdmin } from "@/lib/auth/session";

export async function GET() {
  try {
    return NextResponse.json(await listCategories());
  } catch (error) {
    return apiError(error);
  }
}

export async function PUT(request: Request) {
  try {
    await requireAdmin();
    const result = await upsertCategory(await request.json());
    return NextResponse.json(result, { status: result.success ? 200 : 400 });
  } catch (error) {
    return apiError(error);
  }
}
