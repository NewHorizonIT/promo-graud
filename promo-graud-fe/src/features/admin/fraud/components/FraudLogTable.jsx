import { useState } from 'react';
import { Link } from 'react-router-dom';
import { User, Copy, Check, ChevronDown, ChevronUp, Monitor } from 'lucide-react';

const REASON_MAP = {
  MULTI_ACCOUNT_DEVICE: {
    label: 'Multi-Account',
    className: 'bg-amber-50 text-amber-600 border-amber-200',
  },
  IP_LIMIT_EXCEEDED: { label: 'Rate Limit', className: 'bg-blue-50 text-blue-600 border-blue-200' },
  DEVICE_REUSED: {
    label: 'Device Reused',
    className: 'bg-purple-50 text-purple-600 border-purple-200',
  },
  USER_REUSED: { label: 'User Reused', className: 'bg-rose-50 text-rose-600 border-rose-200' },
  // Legacy
  MULTI_ACCOUNT: {
    label: 'Multi-Account',
    className: 'bg-amber-50 text-amber-600 border-amber-200',
  },
  RATE_LIMIT: { label: 'Rate Limit', className: 'bg-blue-50 text-blue-600 border-blue-200' },
  VPN_DETECTED: { label: 'VPN Detected', className: 'bg-sky-50 text-sky-600 border-sky-200' },
  BOT_DETECTED: {
    label: 'Bot Detected',
    className: 'bg-violet-50 text-violet-600 border-violet-200',
  },
};

function formatDate(iso) {
  if (!iso) return '—';
  return new Date(iso).toLocaleString('vi-VN');
}

function CopyIPButton({ ip }) {
  const [copied, setCopied] = useState(false);
  const handleCopy = (e) => {
    e.stopPropagation();
    navigator.clipboard.writeText(ip).then(() => {
      setCopied(true);
      setTimeout(() => setCopied(false), 1500);
    });
  };
  return (
    <button
      type="button"
      onClick={handleCopy}
      title={copied ? 'Đã sao chép!' : 'Sao chép IP'}
      className={`p-1.5 rounded-lg transition-all cursor-pointer ${
        copied
          ? 'bg-success-bg text-success-text'
          : 'hover:bg-surface-muted text-text-muted hover:text-text-primary'
      }`}
    >
      {copied ? <Check size={14} /> : <Copy size={14} />}
    </button>
  );
}

export default function FraudLogTable({ logs = [] }) {
  const [expandedId, setExpandedId] = useState(null);

  if (!logs.length) {
    return (
      <div className="flex flex-col items-center justify-center py-16 text-center bg-surface border border-border rounded-xl">
        <div className="w-14 h-14 rounded-full bg-surface-muted flex items-center justify-center mb-3 text-2xl">
          🛡️
        </div>
        <p className="text-sm font-semibold text-text-primary">Không có log gian lận</p>
        <p className="text-xs text-text-muted mt-1">Hệ thống chưa phát hiện hành vi gian lận nào</p>
      </div>
    );
  }

  return (
    <div className="bg-surface border border-border rounded-xl overflow-hidden shadow-level-1">
      <div className="overflow-x-auto">
        <table className="w-full text-sm">
          <thead className="bg-surface-muted border-b border-border">
            <tr>
              <th className="text-left py-3 px-4 text-xs font-semibold text-text-muted uppercase tracking-wider">
                User ID
              </th>
              <th className="text-left py-3 px-4 text-xs font-semibold text-text-muted uppercase tracking-wider">
                IP Address
              </th>
              <th className="text-left py-3 px-4 text-xs font-semibold text-text-muted uppercase tracking-wider">
                Lý do
              </th>
              <th className="text-left py-3 px-4 text-xs font-semibold text-text-muted uppercase tracking-wider">
                Voucher Code
              </th>
              <th className="text-left py-3 px-4 text-xs font-semibold text-text-muted uppercase tracking-wider">
                Thời gian
              </th>
              <th className="text-right py-3 px-4 text-xs font-semibold text-text-muted uppercase tracking-wider">
                Thao tác
              </th>
            </tr>
          </thead>
          <tbody className="divide-y divide-border">
            {logs.map((log) => {
              const reasonCfg = REASON_MAP[log.reason] ?? {
                label: log.reason,
                className: 'bg-surface-muted text-text-muted border-border',
              };
              const isExpanded = expandedId === log.id;

              return (
                <>
                  <tr
                    key={log.id}
                    className={`transition-colors ${isExpanded ? 'bg-surface-muted/60' : 'hover:bg-surface-muted/40'}`}
                  >
                    <td className="py-3 px-4 text-text-secondary">
                      {log.user_id ? `#${log.user_id}` : '—'}
                    </td>
                    <td className="py-3 px-4 font-mono text-xs text-text-primary">
                      {log.ip_address ?? '—'}
                    </td>
                    <td className="py-3 px-4">
                      <span
                        className={`inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold border ${reasonCfg.className}`}
                      >
                        {reasonCfg.label}
                      </span>
                    </td>
                    <td className="py-3 px-4 font-mono text-xs text-text-secondary">
                      {log.voucher_code ?? '—'}
                    </td>
                    <td className="py-3 px-4 text-xs text-text-secondary">
                      {formatDate(log.created_at)}
                    </td>

                    {/* ── Action buttons ── */}
                    <td className="py-3 px-4">
                      <div className="flex items-center justify-end gap-1">
                        {/* Xem profile user */}
                        {log.user_id ? (
                          <Link
                            to={`/admin/users/${log.user_id}`}
                            title="Xem profile user"
                            className="p-1.5 rounded-lg hover:bg-surface-muted text-text-muted hover:text-primary transition-all"
                          >
                            <User size={14} />
                          </Link>
                        ) : (
                          <span className="p-1.5 rounded-lg text-text-muted/30 cursor-not-allowed">
                            <User size={14} />
                          </span>
                        )}

                        {/* Sao chép IP */}
                        {log.ip_address && <CopyIPButton ip={log.ip_address} />}

                        {/* Xem thiết bị (expand row) */}
                        <button
                          type="button"
                          title={isExpanded ? 'Ẩn thiết bị' : 'Xem thiết bị'}
                          onClick={() => setExpandedId(isExpanded ? null : log.id)}
                          className="p-1.5 rounded-lg hover:bg-surface-muted text-text-muted hover:text-text-primary transition-all cursor-pointer"
                        >
                          {isExpanded ? <ChevronUp size={14} /> : <ChevronDown size={14} />}
                        </button>
                      </div>
                    </td>
                  </tr>

                  {/* ── Expanded row: device fingerprint ── */}
                  {isExpanded && (
                    <tr key={`${log.id}-expand`} className="bg-surface-muted/40 border-t-0">
                      <td colSpan={6} className="px-4 py-3">
                        <div className="flex items-start gap-2 text-xs text-text-secondary">
                          <Monitor size={13} className="mt-0.5 shrink-0 text-text-muted" />
                          <div>
                            <span className="font-semibold text-text-primary mr-2">
                              Device fingerprint:
                            </span>
                            {log.device_fingerprint ? (
                              <span className="font-mono break-all">{log.device_fingerprint}</span>
                            ) : (
                              <span className="text-text-muted italic">
                                Không có dữ liệu thiết bị
                              </span>
                            )}
                          </div>
                        </div>
                      </td>
                    </tr>
                  )}
                </>
              );
            })}
          </tbody>
        </table>
      </div>
    </div>
  );
}
