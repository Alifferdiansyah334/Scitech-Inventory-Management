"use server";

import { database } from "@/lib/supabase/db";
import { requireAdmin } from "@/lib/auth/session";
import { uploadImage } from "@/lib/backend/uploads";
import { itemSchema } from "@/lib/validators/items";
import type { ActionResult } from "@/types";

const DUPLICATE_CODE = "Kode barang sudah dipakai barang lain.";
// The writes below are guarded against duplicate codes (backed by the unique
// index); when one writes nothing, this tells a taken code from other guards.
async function codeTaken(code: string | null, exceptId: string | null) {
  if (!code) return false;
  const rows = await database()`SELECT 1 AS taken FROM items WHERE upper(code) = upper(${code}::text) AND id IS DISTINCT FROM ${exceptId}::uuid LIMIT 1`;
  return rows.length > 0;
}

export async function createItem(input: unknown): Promise<ActionResult> {
  try {
    const admin = await requireAdmin();
    const v = itemSchema.parse(input);
    const code = v.code || null;
    const gallery = JSON.stringify(v.gallery_image_ids ?? []);
    // Every gallery id must be an item image this admin uploaded, like image_id.
    const rows = await database()`
      INSERT INTO items (name, code, description, category, quantity_total, quantity_available, is_available, image_id, gallery_image_ids, admin_id)
      SELECT ${v.name}, ${code}::text, ${v.description || ""}, ${v.category}, ${v.quantity_total}, ${v.quantity_available}, ${v.is_available}, ${v.image_id || null}, ${gallery}::jsonb, ${admin.user_id}
      WHERE (${v.image_id || null}::text IS NULL OR EXISTS (
        SELECT 1 FROM images WHERE id::text = ${v.image_id || null} AND owner_id = ${admin.user_id} AND bucket = 'item-images'))
        AND NOT EXISTS (SELECT 1 FROM jsonb_array_elements_text(${gallery}::jsonb) AS g(id) WHERE NOT EXISTS (
          SELECT 1 FROM images WHERE id::text = g.id AND owner_id = ${admin.user_id} AND bucket = 'item-images'))
        AND (${code}::text IS NULL OR NOT EXISTS (SELECT 1 FROM items WHERE upper(code) = upper(${code}::text)))
      RETURNING *
    `.catch(async (error) => { if (await codeTaken(code, null)) return []; throw error; });
    if (!rows.length) throw new Error(await codeTaken(code, null) ? DUPLICATE_CODE : "Gambar barang tidak valid.");
    return { success: true, data: rows[0] };
  } catch (error) { return { success: false, error: error instanceof Error ? error.message : "Gagal menambah barang." }; }
}
export async function updateItem(itemId: string, input: unknown): Promise<ActionResult> {
  try {
    await requireAdmin();
    const v = itemSchema.parse(input);
    // Absent gallery keeps the stored one so older clients cannot wipe it.
    const gallery = v.gallery_image_ids ? JSON.stringify(v.gallery_image_ids) : null;
    // Absent code keeps the stored one; "" or null clears it.
    const keepCode = v.code === undefined;
    const code = v.code || null;
    const rows = await database()`
      UPDATE items SET name = ${v.name}, description = ${v.description || ""}, category = ${v.category},
        quantity_total = ${v.quantity_total}, quantity_available = ${v.quantity_available},
        is_available = ${v.is_available}, image_id = ${v.image_id || null},
        gallery_image_ids = COALESCE(${gallery}::jsonb, gallery_image_ids),
        code = CASE WHEN ${keepCode}::boolean THEN code ELSE ${code}::text END
      WHERE id = ${itemId}::uuid
        AND ${v.quantity_total}::integer - ${v.quantity_available}::integer = quantity_total - quantity_available
        AND (${v.image_id || null}::text IS NULL OR EXISTS (
          SELECT 1 FROM images WHERE id::text = ${v.image_id || null} AND bucket = 'item-images'))
        AND NOT EXISTS (SELECT 1 FROM jsonb_array_elements_text(${gallery}::jsonb) AS g(id) WHERE NOT EXISTS (
          SELECT 1 FROM images WHERE id::text = g.id AND bucket = 'item-images'))
        AND (${code}::text IS NULL OR NOT EXISTS (
          SELECT 1 FROM items other WHERE upper(other.code) = upper(${code}::text) AND other.id <> ${itemId}::uuid))
      RETURNING *
    `.catch(async (error) => { if (await codeTaken(code, itemId)) return []; throw error; });
    if (!rows.length) throw new Error(await codeTaken(code, itemId) ? DUPLICATE_CODE : "Barang tidak ditemukan, gambar barang tidak valid, atau stok yang sedang dipinjam berubah. Muat ulang data.");
    return { success: true, data: rows[0] };
  } catch (error) { return { success: false, error: error instanceof Error ? error.message : "Gagal memperbarui barang." }; }
}
export async function toggleItemAvailability(itemId: string, is_available: boolean): Promise<ActionResult> {
  try {
    await requireAdmin();
    if (typeof is_available !== "boolean") throw new Error("Status tidak valid.");
    const rows = await database()`UPDATE items SET is_available = ${is_available} WHERE id = ${itemId}::uuid RETURNING *`;
    if (!rows.length) throw new Error("Barang tidak ditemukan.");
    return { success: true, data: rows[0] };
  } catch (error) { return { success: false, error: error instanceof Error ? error.message : "Gagal mengubah status." }; }
}
export async function deleteItem(itemId: string): Promise<ActionResult> {
  try {
    await requireAdmin();
    const rows = await database()`DELETE FROM items WHERE id = ${itemId}::uuid RETURNING id`;
    if (!rows.length) throw new Error("Barang tidak ditemukan.");
    return { success: true };
  } catch (error) { return { success: false, error: error instanceof Error ? error.message : "Gagal menghapus barang." }; }
}
export async function uploadItemImage(formData: FormData): Promise<ActionResult<{ fileId: string; previewUrl: string }>> {
  try { return { success: true, data: await uploadImage(formData, "item-images") }; }
  catch (error) { return { success: false, error: error instanceof Error ? error.message : "Gagal mengunggah gambar." }; }
}
