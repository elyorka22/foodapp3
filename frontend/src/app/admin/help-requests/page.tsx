'use client';

import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { AdminPageGuard } from '@/components/admin/admin-page-guard';
import { EmptyState, LoadingState } from '@/components/admin/ui';
import { api } from '@/lib/api';
import { getToken } from '@/lib/auth';
import { adminI18n as t } from '@/lib/admin-i18n';

type HelpRequest = {
  id: string;
  phone: string;
  message: string;
  status: string;
  createdAt: string;
};

function whenLabel(iso: string): string {
  const time = new Date(iso);
  if (Number.isNaN(time.getTime())) return '';
  const day = String(time.getDate()).padStart(2, '0');
  const month = String(time.getMonth() + 1).padStart(2, '0');
  const hour = String(time.getHours()).padStart(2, '0');
  const minute = String(time.getMinutes()).padStart(2, '0');
  return `${day}.${month} ${hour}:${minute}`;
}

function HelpRequestsContent() {
  const token = getToken();
  const qc = useQueryClient();
  const list = useQuery({
    queryKey: ['admin-help-requests'],
    queryFn: () => api<{ items: HelpRequest[] }>('/help-requests', { token: token ?? undefined }),
    enabled: !!token,
  });
  const markDone = useMutation({
    mutationFn: (id: string) =>
      api(`/help-requests/${id}/done`, {
        method: 'PATCH',
        token: token ?? undefined,
      }),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['admin-help-requests'] });
    },
  });

  if (list.isLoading) return <LoadingState label={t.loading} />;
  if (list.isError) {
    return (
      <EmptyState
        title={t.noData}
        description={list.error instanceof Error ? list.error.message : ''}
      />
    );
  }

  const items = list.data?.items ?? [];

  return (
    <div className="space-y-4">
      <h1 className="text-xl font-bold">{t.nav.helpRequests}</h1>
      {items.length === 0 ? (
        <p className="text-sm opacity-60">{t.help.empty}</p>
      ) : (
        <ul className="space-y-2">
          {items.map((item) => {
            const done = item.status === 'DONE';
            return (
              <li
                key={item.id}
                className="flex items-start justify-between gap-3 rounded-2xl border bg-white px-4 py-3 dark:border-white/10 dark:bg-zinc-900"
              >
                <div>
                  <p className="font-semibold">{item.phone}</p>
                  {item.message ? <p className="mt-1 text-sm">{item.message}</p> : null}
                  <p className="mt-1 text-xs opacity-60">{whenLabel(item.createdAt)}</p>
                </div>
                {done ? (
                  <span className="text-xs font-semibold text-emerald-600">{t.help.done}</span>
                ) : (
                  <button
                    type="button"
                    className="text-sm font-semibold text-brand-600"
                    disabled={markDone.isPending}
                    onClick={() => markDone.mutate(item.id)}
                  >
                    {t.help.markDone}
                  </button>
                )}
              </li>
            );
          })}
        </ul>
      )}
    </div>
  );
}

export default function AdminHelpRequestsPage() {
  return (
    <AdminPageGuard permission="help">
      <HelpRequestsContent />
    </AdminPageGuard>
  );
}
