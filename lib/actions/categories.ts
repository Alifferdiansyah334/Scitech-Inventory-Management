"use server";

import { database } from "@/lib/supabase/db";
import { requireAdmin, requireProfile } from "@/lib/auth/session";
import { categorySchema } from "@/lib/validators/categories";
import type { ActionResult, ItemCategory } from "@/types";

export async function listCategories(): Promise<ItemCategory[]> {
  await requireProfile();
  return await database()`SELECT name, icon FROM item_categories ORDER BY lower(name), name` as ItemCategory[];
}
export async function upsertCategory(input: unknown): Promise<ActionResult<ItemCategory>> {
  try {
    await requireAdmin();
    const v = categorySchema.parse(input);
    const rows = await database()`
      INSERT INTO item_categories (name, icon) VALUES (${v.name}, ${v.icon})
      ON CONFLICT (name) DO UPDATE SET icon = EXCLUDED.icon
      RETURNING name, icon
    `;
    return { success: true, data: rows[0] as ItemCategory };
  } catch (error) { return { success: false, error: error instanceof Error ? error.message : "Gagal menyimpan kategori." }; }
}
