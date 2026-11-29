import { Link } from 'react-router-dom';
import {
  Megaphone,
  Ticket,
  TrendingUp,
  ShoppingCart,
  ArrowRight,
  Tag,
  Banknote,
} from 'lucide-react';
import { BarChart, Bar, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer } from 'recharts';
import { useCampaigns } from '../../features/admin/campaigns/hooks/useCampaigns';
import { useOverviewStats } from '../../features/admin/analytics/hooks/useAnalytics';
import { formatCurrency } from '../../utils/format';

const STATUS_CONFIG = {
  ACTIVE: { label: 'Active', className: 'bg-green-50 text-green-700 border-green-200' },
  DRAFT: { label: 'Draft', className: 'bg-gray-50 text-gray-500 border-gray-200' },
  INACTIVE: { label: 'Inactive', className: 'bg-amber-50 text-amber-700 border-amber-200' },
  ENDED: { label: 'Ended', className: 'bg-rose-50 text-rose-700 border-rose-200' },
};

function StatCard({ label, value, sub, icon: Icon, iconClass }) {
  return (
    <div className="bg-surface border border-border rounded-xl p-5 shadow-level-1">
      <div className="flex items-start justify-between gap-3">
        <div className="min-w-0">
          <span className="text-xs font-semibold text-text-muted uppercase tracking-wide">
            {label}
          </span>
          <p className="text-3xl font-bold text-text-primary mt-1 truncate">{value ?? '—'}</p>
          {sub && <p className="text-xs text-text-muted mt-1.5">{sub}</p>}
        </div>
        <div
          className={`w-10 h-10 rounded-xl flex items-center justify-center shrink-0 ${iconClass}`}
        >
          <Icon size={20} />
        </div>
      </div>
    </div>
  );
}

export default function DashboardPage() {
  const { data: campaignsPage, isLoading: cLoading } = useCampaigns({ pageSize: 20 });
  const { data: stats, isLoading: sLoading } = useOverviewStats();

  const campaigns = campaignsPage?.data ?? [];

  const totalIssued = Number(stats?.totalVouchersIssued ?? 0);
  const totalRedeemed = Number(stats?.totalRedeemed ?? 0);

  const chartData = [
    { name: 'Phát hành', value: totalIssued },
    { name: 'Đã redeem', value: totalRedeemed },
    { name: 'Còn lại', value: Math.max(0, totalIssued - totalRedeemed) },
  ];

  // Remaining stats rendered as metric label rows below the chart
  const metricRows = [
    { key: 'totalDiscountGiven', label: 'Tổng giảm giá', icon: Tag },
    { key: 'totalRevenue', label: 'Doanh thu từ order', icon: Banknote },
  ].filter(({ key }) => stats?.[key] != null);

  const redemptionSub =
    totalIssued > 0 ? `${Math.round((totalRedeemed / totalIssued) * 100)}% redemption rate` : null;

  const activePct =
    stats?.totalCampaigns > 0
      ? `${Math.round((stats.activeCampaigns / stats.totalCampaigns) * 100)}% tổng campaigns`
      : null;

  return (
    <div className="space-y-6">
      {/* 4 stat cards */}
      <div className="grid grid-cols-2 lg:grid-cols-4 gap-4">
        <StatCard
          label="Tổng Campaigns"
          value={sLoading ? '...' : (stats?.totalCampaigns ?? 0).toLocaleString()}
          sub={activePct}
          icon={Megaphone}
          iconClass="bg-primary-light text-primary"
        />
        <StatCard
          label="Đang hoạt động"
          value={sLoading ? '...' : (stats?.activeCampaigns ?? 0).toLocaleString()}
          sub="campaigns active"
          icon={TrendingUp}
          iconClass="bg-success-bg text-success-text"
        />
        <StatCard
          label="Vouchers phát hành"
          value={sLoading ? '...' : totalIssued.toLocaleString()}
          sub={redemptionSub}
          icon={Ticket}
          iconClass="bg-blue-50 text-blue-600"
        />
        <StatCard
          label="Lượt redeem"
          value={sLoading ? '...' : totalRedeemed.toLocaleString()}
          sub="đơn hàng thành công"
          icon={ShoppingCart}
          iconClass="bg-amber-50 text-amber-600"
        />
      </div>

      {/* Two-column layout */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
        {/* Left: Campaigns gần đây */}
        <div className="bg-surface border border-border rounded-xl p-5 shadow-level-1">
          <div className="flex items-center justify-between mb-4">
            <h2 className="font-bold text-base text-text-primary">Campaigns gần đây</h2>
            <Link
              to="/admin/campaigns"
              className="text-xs text-primary font-semibold hover:underline flex items-center gap-1"
            >
              Xem tất cả <ArrowRight size={12} />
            </Link>
          </div>

          {cLoading ? (
            <div className="space-y-2">
              {[1, 2, 3, 4, 5].map((i) => (
                <div key={i} className="h-10 bg-surface-muted rounded-xl animate-pulse" />
              ))}
            </div>
          ) : campaigns.length === 0 ? (
            <p className="text-sm text-text-muted py-8 text-center">Chưa có campaign nào.</p>
          ) : (
            <div className="space-y-0.5">
              {campaigns.slice(0, 5).map((c) => {
                const sc = STATUS_CONFIG[c.status] ?? {
                  label: c.status,
                  className: 'bg-surface-muted text-text-muted border-border',
                };
                return (
                  <Link
                    key={c.id}
                    to={`/admin/campaigns/${c.id}`}
                    className="flex items-center justify-between px-3 py-2.5 rounded-xl hover:bg-surface-muted transition-colors"
                  >
                    <span className="text-sm font-medium text-text-primary truncate max-w-[200px]">
                      {c.name}
                    </span>
                    <span
                      className={`inline-flex items-center px-2 py-0.5 rounded-full text-xs font-semibold border shrink-0 ${sc.className}`}
                    >
                      {sc.label}
                    </span>
                  </Link>
                );
              })}
            </div>
          )}
        </div>

        {/* Right: Bar chart + metric labels */}
        <div className="bg-surface border border-border rounded-xl p-5 shadow-level-1">
          <h2 className="font-bold text-base text-text-primary mb-4">Tổng quan voucher</h2>

          {sLoading ? (
            <div className="h-[180px] bg-surface-muted rounded-xl animate-pulse" />
          ) : (
            <ResponsiveContainer width="100%" height={180}>
              <BarChart data={chartData} margin={{ top: 4, right: 8, left: -20, bottom: 0 }}>
                <CartesianGrid strokeDasharray="3 3" stroke="var(--color-border, #e5e7eb)" />
                <XAxis dataKey="name" tick={{ fontSize: 12 }} />
                <YAxis tick={{ fontSize: 11 }} allowDecimals={false} />
                <Tooltip formatter={(v) => [v.toLocaleString(), 'Số lượng']} />
                <Bar dataKey="value" fill="#6366f1" radius={[4, 4, 0, 0]} />
              </BarChart>
            </ResponsiveContainer>
          )}

          {/* Dynamic metric labels */}
          {metricRows.length > 0 && (
            <div className="mt-4 pt-4 border-t border-border space-y-3">
              {metricRows.map(({ key, label, icon: Icon }) => (
                <div key={key} className="flex items-center justify-between">
                  <div className="flex items-center gap-2 text-sm text-text-secondary">
                    <Icon size={14} className="text-text-muted shrink-0" />
                    {label}
                  </div>
                  <span className="text-sm font-semibold text-text-primary">
                    {sLoading ? '...' : formatCurrency(stats?.[key] ?? 0)}
                  </span>
                </div>
              ))}
            </div>
          )}
        </div>
      </div>
    </div>
  );
}
