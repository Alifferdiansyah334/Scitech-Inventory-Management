-- Android Direct Supabase: apply after the SIMS base and transition schema.
BEGIN;

-- Apply after sims-setup.sql; the underlying table permissions stay unchanged.
CREATE OR REPLACE FUNCTION sims_private.android_profile()
RETURNS public.profiles
LANGUAGE plpgsql STABLE SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  caller_id uuid := auth.uid();
  actor public.profiles;
BEGIN
  SELECT p.* INTO actor
  FROM public.profiles AS p
  JOIN auth.users AS u ON u.id = p.user_id
  WHERE p.user_id = caller_id AND p.is_active AND u.email_confirmed_at IS NOT NULL;
  IF NOT FOUND THEN
    RAISE SQLSTATE 'PT403' USING MESSAGE = 'Akun tidak aktif atau belum diverifikasi.';
  END IF;
  RETURN actor;
END;
$function$;
REVOKE ALL ON FUNCTION sims_private.android_profile() FROM PUBLIC, anon, authenticated, service_role;

CREATE OR REPLACE FUNCTION public.sims_android_read(operation text)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  actor public.profiles;
  result jsonb;
BEGIN
  -- Only the profile read may initialize a new account. Do not use an Auth
  -- trigger: web registration still creates and maintains its own profiles.
  IF operation = 'profile' THEN
    INSERT INTO public.profiles (user_id, email, full_name, phone, role)
    SELECT u.id, u.email,
      COALESCE(NULLIF(btrim(left(btrim(regexp_replace(
        CASE WHEN jsonb_typeof(u.raw_user_meta_data->'full_name') = 'string'
             THEN u.raw_user_meta_data->>'full_name' END, '[[:cntrl:]]', ' ', 'g')), 120)), ''), 'Pengguna'),
      CASE WHEN jsonb_typeof(u.raw_user_meta_data->'phone') = 'string'
             AND btrim(u.raw_user_meta_data->>'phone') ~ '^[+0-9 ()-]{1,30}$'
           THEN btrim(u.raw_user_meta_data->>'phone') ELSE '' END,
      'client'
    FROM auth.users AS u
    WHERE u.id = auth.uid() AND u.email_confirmed_at IS NOT NULL
      AND NULLIF(btrim(u.email), '') IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM public.profiles AS p WHERE p.user_id = u.id)
    ON CONFLICT DO NOTHING;
  END IF;

  actor := sims_private.android_profile();
  IF operation IN ('admin_loans', 'users', 'procurements') AND actor.role <> 'admin' THEN
    RAISE SQLSTATE 'PT403' USING MESSAGE = 'Akses admin diperlukan.';
  END IF;

  CASE operation
    WHEN 'profile' THEN
      RETURN to_jsonb(actor);
    WHEN 'items' THEN
      SELECT jsonb_agg(to_jsonb(i) || jsonb_build_object('image_url', CASE
        WHEN i.image_id ~* '^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$'
          THEN '/api/images/' || i.image_id || '/'
        ELSE COALESCE(i.image_url, '') END) ORDER BY i.created_at DESC, i.id)
      INTO result FROM public.items AS i;
    WHEN 'categories' THEN
      SELECT jsonb_agg(jsonb_build_object('name', c.name, 'icon', c.icon) ORDER BY c.name)
      INTO result FROM public.item_categories AS c;
    WHEN 'my_loans', 'admin_loans' THEN
      SELECT jsonb_agg(to_jsonb(l) || jsonb_build_object(
        'item', jsonb_build_object('name', i.name),
        'borrower', jsonb_build_object('full_name', b.full_name, 'phone', b.phone)
      ) ORDER BY l.created_at DESC, l.id)
      INTO result FROM public.loans AS l
      JOIN public.items AS i ON i.id = l.item_id
      JOIN public.profiles AS b ON b.user_id = l.borrower_id
      WHERE operation = 'admin_loans' OR l.borrower_id = actor.user_id;
    WHEN 'users' THEN
      SELECT jsonb_agg(to_jsonb(p) ORDER BY p.created_at DESC, p.id)
      INTO result FROM public.profiles AS p;
    WHEN 'procurements' THEN
      SELECT jsonb_agg(to_jsonb(p) || jsonb_build_object('item_name', i.name) ORDER BY p.created_at DESC, p.id)
      INTO result FROM public.procurements AS p
      JOIN public.items AS i ON i.id = p.item_id;
    WHEN 'workspace' THEN
      -- Team activity has no borrower IDs, private contact fields, notes, or evidence.
      SELECT jsonb_agg(jsonb_build_object(
        'id', l.id, 'item_id', l.item_id, 'item_name', i.name, 'category', i.category,
        'borrower_name', b.full_name, 'department', b.department, 'is_mine', l.borrower_id = actor.user_id,
        'quantity', l.quantity, 'status', l.status, 'borrow_date', l.borrow_date, 'return_date', l.return_date
      ) ORDER BY l.created_at DESC, l.id)
      INTO result FROM public.loans AS l
      JOIN public.items AS i ON i.id = l.item_id
      JOIN public.profiles AS b ON b.user_id = l.borrower_id
      WHERE l.status IN ('approved', 'borrowed', 'overdue', 'returning', 'needs_review');
      -- Same explicitly public support contacts as lib/backend/admin-contacts.ts.
      RETURN jsonb_build_object('activity', COALESCE(result, '[]'::jsonb), 'admin_contacts',
        '[{"id":"admin-1","name":"Admin 1","phone":"6288212854299"},{"id":"admin-2","name":"Admin 2","phone":"6288289375343"}]'::jsonb);
    ELSE
      RAISE SQLSTATE 'PT400' USING MESSAGE = 'Operasi baca tidak valid.';
  END CASE;
  RETURN COALESCE(result, '[]'::jsonb);
END;
$function$;
REVOKE ALL ON FUNCTION public.sims_android_read(text) FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.sims_android_read(text) TO authenticated;

CREATE OR REPLACE FUNCTION public.sims_android_upload(bucket text, content text)
RETURNS uuid
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  actor public.profiles := sims_private.android_profile();
  image_data bytea;
  mime text;
  new_image_id uuid;
BEGIN
  IF bucket IS NULL OR bucket NOT IN ('item-images', 'return-images') THEN
    RAISE SQLSTATE 'PT400' USING MESSAGE = 'Kategori foto tidak valid.';
  END IF;
  IF bucket = 'item-images' AND actor.role <> 'admin' THEN
    RAISE SQLSTATE 'PT403' USING MESSAGE = 'Akses admin diperlukan.';
  END IF;
  -- Base64 length for at most 2 MiB, checked before allocating decoded bytes.
  IF octet_length(content) > 2796204 THEN
    RAISE SQLSTATE 'PT413' USING MESSAGE = 'Ukuran gambar maksimal 2MB.';
  END IF;
  BEGIN
    image_data := decode(content, 'base64');
  EXCEPTION WHEN invalid_parameter_value THEN
    RAISE SQLSTATE 'PT400' USING MESSAGE = 'Data foto tidak valid.';
  END;
  IF octet_length(image_data) > 2097152 THEN
    RAISE SQLSTATE 'PT413' USING MESSAGE = 'Ukuran gambar maksimal 2MB.';
  END IF;
  mime := CASE
    WHEN substring(image_data FROM 1 FOR 3) = '\xffd8ff'::bytea THEN 'image/jpeg'
    WHEN substring(image_data FROM 1 FOR 8) = '\x89504e470d0a1a0a'::bytea THEN 'image/png'
    WHEN substring(image_data FROM 1 FOR 4) = '\x52494646'::bytea
     AND substring(image_data FROM 9 FOR 4) = '\x57454250'::bytea THEN 'image/webp'
  END;
  IF mime IS NULL THEN
    RAISE SQLSTATE 'PT400' USING MESSAGE = 'Gunakan gambar JPG, PNG, atau WEBP yang valid.';
  END IF;
  INSERT INTO public.images (owner_id, bucket, content_type, data)
  VALUES (actor.user_id, bucket, mime, image_data)
  RETURNING id INTO new_image_id;
  RETURN new_image_id;
END;
$function$;
REVOKE ALL ON FUNCTION public.sims_android_upload(text, text) FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.sims_android_upload(text, text) TO authenticated;

-- PostgREST negotiates scalar binary results via a domain named for the media type.
DO $media$
BEGIN
  IF to_regtype('public."application/octet-stream"') IS NULL THEN
    CREATE DOMAIN public."application/octet-stream" AS bytea;
  END IF;
END;
$media$;

CREATE OR REPLACE FUNCTION public.sims_android_image(image_id uuid)
RETURNS public."application/octet-stream"
LANGUAGE plpgsql STABLE SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  actor public.profiles := sims_private.android_profile();
  image_data bytea;
BEGIN
  SELECT i.data INTO image_data
  FROM public.images AS i
  WHERE i.id = image_id AND (
    i.bucket = 'item-images' OR i.owner_id = actor.user_id OR actor.role = 'admin'
    OR EXISTS (SELECT 1 FROM public.loans AS l
      WHERE l.borrower_id = actor.user_id AND l.admin_image_id = i.id::text)
  );
  IF NOT FOUND THEN
    RAISE SQLSTATE 'PT404' USING MESSAGE = 'Foto tidak ditemukan.';
  END IF;
  PERFORM set_config('response.headers', '[{"Cache-Control":"private, no-store"},{"X-Content-Type-Options":"nosniff"}]', true);
  RETURN image_data;
END;
$function$;
REVOKE ALL ON FUNCTION public.sims_android_image(uuid) FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.sims_android_image(uuid) TO authenticated;
NOTIFY pgrst, 'reload schema';

-- Fixed Android mutations. Callers cannot supply the actor or bypass stock transitions.
CREATE OR REPLACE FUNCTION public.sims_android_write(operation text, payload jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $android_write$
DECLARE
  actor public.profiles;
  item_row public.items;
  loan_row public.loans;
  procurement_row public.procurements;
  v_id uuid;
  v_action text;
  v_status text;
  v_name text;
  v_code text;
  v_image text;
  v_gallery jsonb;
  v_photo text;
  v_icon text;
  v_note text;
  v_total integer;
  v_available integer;
  v_quantity integer;
  v_borrow timestamptz;
  v_return timestamptz;
  v_result jsonb;
BEGIN
  actor := sims_private.android_profile();
  IF jsonb_typeof(payload) IS DISTINCT FROM 'object' THEN
    RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Data permintaan tidak valid.';
  END IF;

  IF operation IN ('create_item', 'update_item', 'delete_item', 'upsert_category',
                   'create_procurement', 'update_procurement', 'update_user')
     AND actor.role IS DISTINCT FROM 'admin' THEN
    RAISE EXCEPTION USING ERRCODE = '42501', MESSAGE = 'Aksi ini hanya untuk admin.';
  END IF;

  IF operation IN ('update_item', 'delete_item', 'loan_action', 'update_procurement', 'update_user') THEN
    v_id := (payload ->> 'id')::uuid;
    IF v_id IS NULL THEN
      RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'ID wajib diisi.';
    END IF;
  END IF;

  CASE operation
  WHEN 'create_item', 'update_item' THEN
    v_name := payload ->> 'name';
    IF jsonb_typeof(payload -> 'name') IS DISTINCT FROM 'string'
       OR char_length(btrim(v_name)) NOT BETWEEN 1 AND 160 OR char_length(v_name) > 160 THEN
      RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Nama barang wajib diisi (maksimal 160 karakter).';
    END IF;
    IF jsonb_typeof(payload -> 'category') IS DISTINCT FROM 'string'
       OR btrim(payload ->> 'category') = '' THEN
      RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Kategori barang wajib diisi.';
    END IF;
    IF payload ? 'description' AND (jsonb_typeof(payload -> 'description') <> 'string'
                                     OR char_length(payload ->> 'description') > 2000) THEN
      RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Deskripsi barang maksimal 2000 karakter.';
    END IF;
    IF payload ? 'code' AND jsonb_typeof(payload -> 'code') NOT IN ('string', 'null') THEN
      RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Kode barang tidak valid.';
    END IF;
    v_code := nullif(upper(btrim(payload ->> 'code')), '');
    IF v_code IS NOT NULL AND v_code !~ '^[A-Z0-9][A-Z0-9-]{0,15}$' THEN
      RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Kode hanya huruf, angka, dan tanda hubung (maksimal 16 karakter).';
    END IF;
    IF jsonb_typeof(payload -> 'quantity_total') NOT IN ('number', 'string')
       OR jsonb_typeof(payload -> 'quantity_available') NOT IN ('number', 'string')
       OR coalesce(payload ->> 'quantity_total', '') !~ '^[0-9]+$'
       OR coalesce(payload ->> 'quantity_available', '') !~ '^[0-9]+$' THEN
      RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Stok total dan stok tersedia harus berupa bilangan bulat nonnegatif.';
    END IF;
    v_total := (payload ->> 'quantity_total')::integer;
    v_available := (payload ->> 'quantity_available')::integer;
    IF v_available > v_total THEN
      RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Stok tersedia tidak boleh melebihi stok total.';
    END IF;
    IF payload ? 'is_available' AND jsonb_typeof(payload -> 'is_available') <> 'boolean' THEN
      RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Status ketersediaan tidak valid.';
    END IF;

    IF operation = 'update_item' THEN
      SELECT i.* INTO item_row FROM public.items i WHERE i.id = v_id FOR NO KEY UPDATE;
      IF NOT FOUND THEN
        RAISE EXCEPTION USING ERRCODE = 'PT404', MESSAGE = 'Barang tidak ditemukan.';
      END IF;
      IF v_total - v_available <> item_row.quantity_total - item_row.quantity_available THEN
        RAISE EXCEPTION USING ERRCODE = 'PT409', MESSAGE = 'Stok yang sedang dipinjam berubah. Muat ulang data.';
      END IF;
    END IF;

    v_image := nullif(payload ->> 'image_id', '');
    IF payload ? 'image_id' AND jsonb_typeof(payload -> 'image_id') <> 'string' THEN
      RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Gambar barang tidak valid.';
    END IF;
    v_gallery := payload -> 'gallery_image_ids';
    IF v_gallery IS NOT NULL THEN
      IF jsonb_typeof(v_gallery) <> 'array' THEN
        RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Galeri foto tidak valid.';
      END IF;
      IF jsonb_array_length(v_gallery) > 8 THEN
        RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Galeri barang maksimal 8 foto.';
      END IF;
      IF EXISTS (SELECT 1 FROM jsonb_array_elements(v_gallery) AS g(photo) WHERE jsonb_typeof(g.photo) <> 'string') THEN
        RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Foto galeri tidak valid.';
      END IF;
      IF EXISTS (
        SELECT 1 FROM jsonb_array_elements_text(v_gallery) AS g(photo)
        GROUP BY g.photo HAVING count(*) > 1
      ) THEN
        RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Foto galeri tidak boleh duplikat.';
      END IF;
    END IF;

    -- Retaining an existing photo is permitted across admins; new links must be owned.
    FOR v_photo IN
      SELECT g.photo FROM jsonb_array_elements_text(coalesce(v_gallery, '[]'::jsonb)) AS g(photo)
      UNION SELECT v_image WHERE v_image IS NOT NULL
    LOOP
      PERFORM 1 FROM public.images m
      WHERE m.id = v_photo::uuid AND m.id::text = v_photo AND m.bucket = 'item-images'
        AND (m.owner_id = actor.user_id OR v_photo = item_row.image_id OR item_row.gallery_image_ids ? v_photo)
      FOR KEY SHARE;
      IF NOT FOUND THEN
        RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Gambar barang tidak valid atau bukan milik akun ini.';
      END IF;
    END LOOP;

    IF operation = 'create_item' THEN
      INSERT INTO public.items AS i (name, code, description, category, quantity_total,
        quantity_available, is_available, image_id, gallery_image_ids, admin_id)
      VALUES (v_name, v_code, coalesce(payload ->> 'description', ''), payload ->> 'category',
        v_total, v_available, coalesce((payload ->> 'is_available')::boolean, true),
        v_image, coalesce(v_gallery, '[]'::jsonb), actor.user_id)
      RETURNING to_jsonb(i) INTO v_result;
    ELSE
      UPDATE public.items i SET name = v_name, description = coalesce(payload ->> 'description', ''),
        category = payload ->> 'category', quantity_total = v_total, quantity_available = v_available,
        is_available = coalesce((payload ->> 'is_available')::boolean, true),
        image_id = v_image, gallery_image_ids = coalesce(v_gallery, i.gallery_image_ids),
        code = CASE WHEN payload ? 'code' THEN v_code ELSE i.code END
      WHERE i.id = v_id RETURNING to_jsonb(i) INTO v_result;
    END IF;

  WHEN 'delete_item' THEN
    DELETE FROM public.items i WHERE i.id = v_id;
    IF NOT FOUND THEN
      RAISE EXCEPTION USING ERRCODE = 'PT404', MESSAGE = 'Barang tidak ditemukan.';
    END IF;

  WHEN 'upsert_category' THEN
    v_name := btrim(payload ->> 'name');
    v_icon := payload ->> 'icon';
    IF jsonb_typeof(payload -> 'name') IS DISTINCT FROM 'string' OR char_length(v_name) NOT BETWEEN 1 AND 60 THEN
      RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Nama kategori wajib diisi (maksimal 60 karakter).';
    END IF;
    IF v_icon IS NULL OR v_icon NOT IN ('camera','drone','audio','projector','tools','tripod','laptop',
      'robot','cable','lighting','phone','game','book','science','sport','box') THEN
      RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Ikon kategori tidak valid.';
    END IF;
    INSERT INTO public.item_categories (name, icon) VALUES (v_name, v_icon)
    ON CONFLICT (name) DO UPDATE SET icon = excluded.icon
    RETURNING jsonb_build_object('name', name, 'icon', icon) INTO v_result;

  WHEN 'create_loan' THEN
    IF jsonb_typeof(payload -> 'quantity') NOT IN ('number', 'string')
       OR coalesce(payload ->> 'quantity', '') !~ '^[0-9]+$' THEN
      RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Jumlah pinjaman harus berupa bilangan bulat positif.';
    END IF;
    v_quantity := (payload ->> 'quantity')::integer;
    IF v_quantity < 1 THEN
      RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Jumlah pinjaman minimal satu unit.';
    END IF;
    IF jsonb_typeof(payload -> 'purpose') IS DISTINCT FROM 'string'
       OR char_length(payload ->> 'purpose') NOT BETWEEN 5 AND 500 THEN
      RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Tujuan peminjaman harus 5–500 karakter.';
    END IF;
    IF coalesce(payload ->> 'borrow_date', '') !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}([T ].+)?$'
       OR coalesce(payload ->> 'return_date', '') !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}([T ].+)?$' THEN
      RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Tanggal pinjam dan kembali tidak valid.';
    END IF;
    v_borrow := (payload ->> 'borrow_date')::timestamptz;
    v_return := (payload ->> 'return_date')::timestamptz;
    IF v_return < v_borrow THEN
      RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Tanggal kembali harus setelah atau sama dengan tanggal pinjam.';
    END IF;
    IF v_borrow < now() - interval '5 minutes' OR v_return < now() THEN
      RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Tanggal peminjaman tidak boleh di masa lalu.';
    END IF;
    v_id := (payload ->> 'item_id')::uuid;
    -- Pending requests do not reserve stock. Approval rechecks stock atomically.
    INSERT INTO public.loans AS l (item_id, borrower_id, quantity, purpose, borrow_date, return_date)
    SELECT i.id, actor.user_id, v_quantity, payload ->> 'purpose', v_borrow, v_return
    FROM public.items i WHERE i.id = v_id AND i.is_available AND i.quantity_available >= v_quantity
    RETURNING to_jsonb(l) INTO v_result;
    IF NOT FOUND THEN
      RAISE EXCEPTION USING ERRCODE = 'PT409', MESSAGE = 'Barang tidak tersedia atau stok tidak cukup.';
    END IF;

  WHEN 'loan_action' THEN
    v_action := payload ->> 'action';
    IF v_action IS NULL OR v_action NOT IN ('approve','reject','handover','cancel','flagIssue','requestReturn','confirmReturn') THEN
      RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Aksi pinjaman tidak valid.';
    END IF;
    IF v_action NOT IN ('cancel', 'requestReturn') AND actor.role IS DISTINCT FROM 'admin' THEN
      RAISE EXCEPTION USING ERRCODE = '42501', MESSAGE = 'Aksi ini hanya untuk admin.';
    END IF;
    -- Lock loan before touching stock, matching the web actions.
    SELECT l.* INTO loan_row FROM public.loans l WHERE l.id = v_id
      AND (l.borrower_id = actor.user_id OR (actor.role = 'admin' AND v_action <> 'requestReturn'))
    FOR NO KEY UPDATE;
    IF NOT FOUND THEN
      RAISE EXCEPTION USING ERRCODE = 'PT404', MESSAGE = 'Pinjaman tidak ditemukan untuk akun ini.';
    END IF;

    IF v_action IN ('approve', 'reject', 'confirmReturn', 'cancel') THEN
      v_note := nullif(payload ->> 'admin_note', '');
      IF (payload ? 'admin_note' AND jsonb_typeof(payload -> 'admin_note') <> 'string')
         OR char_length(v_note) > 1000 THEN
        RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Catatan maksimal 1000 karakter.';
      END IF;
    ELSIF v_action = 'requestReturn' THEN
      v_note := nullif(payload ->> 'user_note', '');
      IF (payload ? 'user_note' AND jsonb_typeof(payload -> 'user_note') <> 'string')
         OR char_length(v_note) > 1000 THEN
        RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Catatan maksimal 1000 karakter.';
      END IF;
    END IF;

    IF v_action IN ('approve', 'handover', 'requestReturn') THEN
      v_image := nullif(payload ->> (CASE WHEN v_action = 'requestReturn' THEN 'return_image_id' ELSE 'admin_image_id' END), '');
      IF v_image IS NULL AND v_action <> 'approve' THEN
        RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Foto kondisi barang wajib diunggah.';
      ELSIF v_image IS NOT NULL THEN
        PERFORM 1 FROM public.images m WHERE m.id = v_image::uuid AND m.id::text = v_image
          AND m.owner_id = actor.user_id AND m.bucket = 'return-images' FOR KEY SHARE;
        IF NOT FOUND THEN
          RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Foto kondisi barang tidak valid atau bukan milik akun ini.';
        END IF;
      END IF;
    END IF;

    CASE v_action
    WHEN 'approve' THEN
      IF loan_row.status <> 'pending' THEN
        RAISE EXCEPTION USING ERRCODE = 'PT409', MESSAGE = 'Pinjaman sudah diproses.';
      END IF;
      UPDATE public.items i SET quantity_available = i.quantity_available - loan_row.quantity
      WHERE i.id = loan_row.item_id AND i.is_available AND i.quantity_available >= loan_row.quantity;
      IF NOT FOUND THEN
        RAISE EXCEPTION USING ERRCODE = 'PT409', MESSAGE = 'Barang tidak tersedia atau stok tidak cukup.';
      END IF;
      UPDATE public.loans l SET status = 'approved', approved_at = now(), admin_id = actor.user_id,
        admin_note = v_note, admin_image_id = v_image WHERE l.id = v_id RETURNING to_jsonb(l) INTO v_result;
    WHEN 'reject' THEN
      IF loan_row.status <> 'pending' THEN
        RAISE EXCEPTION USING ERRCODE = 'PT409', MESSAGE = 'Pinjaman sudah diproses.';
      END IF;
      UPDATE public.loans l SET status = 'rejected', admin_id = actor.user_id, admin_note = v_note
      WHERE l.id = v_id RETURNING to_jsonb(l) INTO v_result;
    WHEN 'handover' THEN
      IF loan_row.status <> 'approved' THEN
        RAISE EXCEPTION USING ERRCODE = 'PT409', MESSAGE = 'Serah terima memerlukan pinjaman yang disetujui.';
      END IF;
      UPDATE public.loans l SET status = 'borrowed', handed_over_at = now(), admin_id = actor.user_id,
        admin_image_id = v_image WHERE l.id = v_id RETURNING to_jsonb(l) INTO v_result;
    WHEN 'cancel' THEN
      IF coalesce(char_length(v_note), 0) < 3 THEN
        RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Alasan pembatalan minimal 3 karakter.';
      END IF;
      IF NOT ((loan_row.status = 'pending' AND loan_row.borrower_id = actor.user_id)
           OR (actor.role = 'admin' AND loan_row.status IN ('pending', 'approved'))) THEN
        RAISE EXCEPTION USING ERRCODE = 'PT409', MESSAGE = 'Pengajuan sudah diproses dan tidak dapat dibatalkan oleh akun ini.';
      END IF;
      IF loan_row.status = 'approved' THEN
        UPDATE public.items i SET quantity_available = i.quantity_available + loan_row.quantity WHERE i.id = loan_row.item_id;
      END IF;
      UPDATE public.loans l SET status = 'cancelled', admin_note = v_note
      WHERE l.id = v_id RETURNING to_jsonb(l) INTO v_result;
    WHEN 'flagIssue' THEN
      v_note := payload ->> 'issue_note';
      IF jsonb_typeof(payload -> 'issue_note') IS DISTINCT FROM 'string'
         OR char_length(v_note) NOT BETWEEN 5 AND 1000 THEN
        RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Catatan masalah harus 5–1000 karakter.';
      END IF;
      IF loan_row.status <> 'returning' THEN
        RAISE EXCEPTION USING ERRCODE = 'PT409', MESSAGE = 'Hanya pengembalian yang menunggu pemeriksaan dapat ditandai bermasalah.';
      END IF;
      UPDATE public.loans l SET status = 'needs_review', issue_note = v_note, admin_id = actor.user_id
      WHERE l.id = v_id RETURNING to_jsonb(l) INTO v_result;
    WHEN 'requestReturn' THEN
      IF loan_row.status NOT IN ('borrowed', 'overdue', 'needs_review') THEN
        RAISE EXCEPTION USING ERRCODE = 'PT409', MESSAGE = 'Pinjaman tidak aktif atau pengembalian sudah diajukan.';
      END IF;
      UPDATE public.loans l SET status = 'returning', return_requested_at = now(), return_image_id = v_image,
        user_note = v_note WHERE l.id = v_id RETURNING to_jsonb(l) INTO v_result;
    WHEN 'confirmReturn' THEN
      IF coalesce(payload ->> 'actual_return_date', '') !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}([T ].+)?$' THEN
        RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Tanggal konfirmasi pengembalian tidak valid.';
      END IF;
      v_return := (payload ->> 'actual_return_date')::timestamptz;
      IF loan_row.status NOT IN ('returning', 'needs_review') THEN
        RAISE EXCEPTION USING ERRCODE = 'PT409', MESSAGE = 'Pinjaman tidak aktif atau pengembalian sudah dikonfirmasi.';
      END IF;
      UPDATE public.items i SET quantity_available = i.quantity_available + loan_row.quantity WHERE i.id = loan_row.item_id;
      UPDATE public.loans l SET status = 'returned', admin_id = actor.user_id,
        admin_note = v_note, actual_return_date = v_return WHERE l.id = v_id RETURNING to_jsonb(l) INTO v_result;
    END CASE;

  WHEN 'create_procurement' THEN
    IF jsonb_typeof(payload -> 'quantity') IS DISTINCT FROM 'number'
       OR coalesce(payload ->> 'quantity', '') !~ '^[0-9]+$' THEN
      RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Jumlah pengadaan harus berupa bilangan bulat positif.';
    END IF;
    v_quantity := (payload ->> 'quantity')::integer;
    IF v_quantity < 1 THEN
      RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Jumlah pengadaan minimal satu unit.';
    END IF;
    IF jsonb_typeof(payload -> 'supplier') IS DISTINCT FROM 'string'
       OR char_length(payload ->> 'supplier') NOT BETWEEN 2 AND 160 THEN
      RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Nama pemasok harus 2–160 karakter.';
    END IF;
    IF jsonb_typeof(payload -> 'unit_cost') IS DISTINCT FROM 'number'
       OR (payload ->> 'unit_cost')::numeric < 0 THEN
      RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Harga satuan harus berupa angka nonnegatif.';
    END IF;
    IF payload ->> 'expected_at' IS NOT NULL AND (payload ->> 'expected_at') !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' THEN
      RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Tanggal perkiraan pengadaan tidak valid.';
    END IF;
    v_id := (payload ->> 'item_id')::uuid;
    IF v_id IS NULL THEN
      RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Barang pengadaan wajib dipilih.';
    END IF;
    INSERT INTO public.procurements AS p (item_id, quantity, supplier, unit_cost, expected_at, created_by)
    VALUES (v_id, v_quantity, payload ->> 'supplier', (payload ->> 'unit_cost')::numeric,
      (payload ->> 'expected_at')::date, actor.user_id)
    RETURNING to_jsonb(p) INTO v_result;

  WHEN 'update_procurement' THEN
    v_status := payload ->> 'status';
    IF v_status IS NULL OR v_status NOT IN ('received', 'cancelled') THEN
      RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Status pengadaan tidak valid.';
    END IF;
    UPDATE public.procurements p SET status = v_status,
      received_at = CASE WHEN v_status = 'received' THEN now() END
    WHERE p.id = v_id AND p.status = 'ordered'
    RETURNING p.* INTO procurement_row;
    IF NOT FOUND THEN
      RAISE EXCEPTION USING ERRCODE = 'PT409', MESSAGE = 'Pengadaan tidak ditemukan atau sudah diproses. Muat ulang data.';
    END IF;
    IF v_status = 'received' THEN
      UPDATE public.items i SET quantity_total = i.quantity_total + procurement_row.quantity,
        quantity_available = i.quantity_available + procurement_row.quantity WHERE i.id = procurement_row.item_id;
    END IF;
    v_result := to_jsonb(procurement_row);

  WHEN 'update_user' THEN
    IF v_id = actor.user_id THEN
      RAISE EXCEPTION USING ERRCODE = '42501', MESSAGE = 'Peran dan status akun sendiri tidak dapat diubah.';
    END IF;
    IF payload ? 'role' THEN
      v_status := payload ->> 'role';
      IF v_status IS NULL OR v_status NOT IN ('admin', 'client') THEN
        RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Peran pengguna tidak valid.';
      END IF;
      UPDATE public.profiles p
      SET role = (jsonb_populate_record(NULL::public.profiles, jsonb_build_object('role', v_status))).role
      WHERE p.user_id = v_id;
      v_result := jsonb_build_object('userId', v_id, 'role', v_status);
    ELSE
      IF jsonb_typeof(payload -> 'is_active') IS DISTINCT FROM 'boolean' THEN
        RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Status pengguna tidak valid.';
      END IF;
      UPDATE public.profiles p SET is_active = (payload ->> 'is_active')::boolean WHERE p.user_id = v_id;
      v_result := jsonb_build_object('userId', v_id, 'isActive', payload -> 'is_active');
    END IF;
    IF NOT FOUND THEN
      RAISE EXCEPTION USING ERRCODE = 'PT404', MESSAGE = 'Pengguna tidak ditemukan.';
    END IF;

  WHEN 'update_profile' THEN
    IF EXISTS (SELECT 1 FROM jsonb_each(payload) AS f(key, value)
               WHERE f.key NOT IN ('full_name', 'department', 'phone', 'avatar_url') OR jsonb_typeof(f.value) <> 'string') THEN
      RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Data profil berisi kolom atau nilai yang tidak diizinkan.';
    END IF;
    IF char_length(payload ->> 'full_name') NOT BETWEEN 2 AND 120 THEN
      RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Nama lengkap harus 2–120 karakter.';
    END IF;
    IF char_length(payload ->> 'department') > 120 THEN
      RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Nama departemen maksimal 120 karakter.';
    END IF;
    IF (payload ->> 'phone') !~ '^[+0-9 ()-]{0,30}$' THEN
      RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Nomor telepon tidak valid.';
    END IF;
    IF char_length(payload ->> 'avatar_url') > 2000 OR (nullif(payload ->> 'avatar_url', '') IS NOT NULL
        AND (payload ->> 'avatar_url') !~* '^https?://[^/[:space:]?#]+[^[:space:]]*$') THEN
      RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'URL avatar harus berupa alamat HTTP atau HTTPS yang valid.';
    END IF;
    UPDATE public.profiles p SET full_name = coalesce(payload ->> 'full_name', p.full_name),
      department = coalesce(payload ->> 'department', p.department), phone = coalesce(payload ->> 'phone', p.phone),
      avatar_url = coalesce(payload ->> 'avatar_url', p.avatar_url)
    WHERE p.user_id = actor.user_id RETURNING to_jsonb(p) INTO v_result;
    IF NOT FOUND THEN
      RAISE EXCEPTION USING ERRCODE = 'PT404', MESSAGE = 'Profil tidak ditemukan.';
    END IF;

  ELSE
    RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Operasi tidak dikenal.';
  END CASE;

  RETURN jsonb_build_object('success', true, 'data', v_result);
EXCEPTION
  WHEN unique_violation THEN
    IF operation IN ('create_item', 'update_item') THEN
      RAISE EXCEPTION USING ERRCODE = 'PT409', MESSAGE = 'Kode barang sudah dipakai barang lain.';
    END IF;
    RAISE EXCEPTION USING ERRCODE = 'PT409', MESSAGE = 'Data tersebut sudah ada.';
  WHEN foreign_key_violation THEN
    IF operation = 'delete_item' THEN
      RAISE EXCEPTION USING ERRCODE = 'PT409', MESSAGE = 'Barang masih terhubung dengan pinjaman atau pengadaan dan tidak dapat dihapus.';
    ELSIF operation = 'create_procurement' THEN
      RAISE EXCEPTION USING ERRCODE = 'PT404', MESSAGE = 'Barang pengadaan tidak ditemukan.';
    END IF;
    RAISE EXCEPTION USING ERRCODE = 'PT409', MESSAGE = 'Data terkait tidak lagi tersedia. Muat ulang data.';
  WHEN data_exception THEN
    RAISE EXCEPTION USING ERRCODE = 'PT400', MESSAGE = 'Format ID, tanggal, atau angka tidak valid, atau nilainya di luar batas.';
  WHEN check_violation THEN
    RAISE EXCEPTION USING ERRCODE = 'PT409', MESSAGE = 'Perubahan bertentangan dengan stok atau keadaan data saat ini. Muat ulang data.';
END;
$android_write$;

REVOKE ALL ON FUNCTION public.sims_android_write(text, jsonb) FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.sims_android_write(text, jsonb) TO authenticated;

-- Only signed APKs and their release manifest belong in this public bucket.
INSERT INTO storage.buckets (id, name, public)
VALUES ('sims-releases', 'sims-releases', true)
ON CONFLICT (id) DO NOTHING;

NOTIFY pgrst, 'reload schema';
COMMIT;
