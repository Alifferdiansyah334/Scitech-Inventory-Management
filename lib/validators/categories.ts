import { z } from "zod";

// Fixed preset the clients map to their own icon set; keep in sync with item_categories_icon_check.
export const CATEGORY_ICONS = ["camera", "drone", "audio", "projector", "tools", "tripod", "laptop", "robot", "cable", "lighting", "phone", "game", "book", "science", "sport", "box"] as const;

export const categorySchema = z.object({
  name: z.string().trim().min(1, "Nama kategori wajib diisi.").max(60, "Nama kategori maksimal 60 karakter."),
  icon: z.enum(CATEGORY_ICONS, "Ikon kategori tidak valid.")
});
