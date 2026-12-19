import type { CATEGORY_ICONS } from "@/lib/validators/categories";

export type UserRole = "admin" | "client";
export type LoanStatus = "pending" | "approved" | "rejected" | "returned" | "overdue" | "returning" | "borrowed" | "cancelled" | "needs_review";

export type ActionResult<T = unknown> = {
  success: boolean;
  data?: T;
  error?: string;
  status?: number;
};

export type SessionCookie = {
  secret: string;
  userId: string;
  role: UserRole;
  email: string;
  name: string;
};

export type Profile = {
  id?: string;
  user_id: string;
  full_name: string;
  email: string;
  role: UserRole;
  department?: string;
  phone?: string;
  avatar_url?: string;
  created_at: string;
  is_active?: boolean;
};

export type Item = {
  id: string;
  code?: string | null;
  name: string;
  description?: string;
  category: string;
  quantity_total: number;
  quantity_available: number;
  image_id?: string;
  gallery_image_ids: string[];
  image_url?: string;
  is_available: boolean;
  created_at: string;
};

export type CategoryIcon = (typeof CATEGORY_ICONS)[number];
export type ItemCategory = { name: string; icon: CategoryIcon };

export type Loan = {
  id: string;
  item_id: string;
  borrower_id: string;
  quantity: number;
  purpose: string;
  borrow_date: string;
  return_date: string;
  actual_return_date?: string;
  status: LoanStatus;
  admin_id?: string;
  admin_note?: string;
  admin_image_id?: string;
  return_image_id?: string;
  return_image_url?: string;
  user_note?: string;
  created_at: string;
  item?: Item;
  borrower?: Profile;
  admin?: Profile;
};

export type DashboardStat = {
  label: string;
  value: number | string;
  helper: string;
};

export type DashboardChartPoint = {
  label: string;
  value: number;
};

export type DashboardData = {
  stats: DashboardStat[];
  monthlyLoans: DashboardChartPoint[];
  statusDistribution: DashboardChartPoint[];
  returnTrend: DashboardChartPoint[];
  recentLoans: Loan[];
  topBorrowers: DashboardChartPoint[];
  frequentLateReturns: DashboardChartPoint[];
};

export type HistoryFilters = {
  status?: LoanStatus;
  borrowerId?: string;
  itemId?: string;
  search?: string;
  from?: string;
  to?: string;
};

export type ReportRow = {
  loanId: string;
  itemName: string;
  borrowerName: string;
  status: LoanStatus;
  quantity: number;
  borrowDate: string;
  returnDate: string;
  actualReturnDate?: string;
};
