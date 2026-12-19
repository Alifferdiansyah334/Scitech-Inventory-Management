import { z } from "zod";

// code: optional admin-typed item code, stored uppercase; "" or null clears it.
export const itemSchema = z.object({
  name: z.string().min(1).max(160),
  code: z.string().trim().toUpperCase()
    .regex(/^(?:[A-Z0-9][A-Z0-9-]{0,15})?$/, "Kode hanya huruf, angka, dan tanda hubung (maks. 16).").nullable().optional(),
  description: z.string().max(2000).optional().or(z.literal("")),
  category: z.string().min(1),
  quantity_total: z.coerce.number().int().min(0),
  quantity_available: z.coerce.number().int().min(0),
  is_available: z.boolean().default(true),
  image_id: z.string().optional(),
  gallery_image_ids: z.array(z.string().uuid("Foto galeri tidak valid.")).max(8, "Galeri barang maksimal 8 foto.")
    .refine((ids) => new Set(ids).size === ids.length, "Foto galeri tidak boleh duplikat.").optional()
}).refine((value) => value.quantity_available <= value.quantity_total, {
  path: ["quantity_available"],
  message: "Stok tersedia tidak boleh melebihi stok total."
});
