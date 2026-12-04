// app/workspaces/[workspaceId]/items/page.tsx — a SERVER component. No "use client" here.
//
// The four steps every content page follows (route `app-architecture`):
//   1. route input   2. guards   3. initial data   4. chrome + ONE client container
// The imports below are placeholders: point them at the app's own modules.

import { notFound, redirect } from 'next/navigation'

import { NewItemButton } from '@/features/items/components/NewItemButton'
import { getSession } from '@/lib/auth/session'
import { getItems, getSettings } from '@/lib/server/actions/items'
import { PageShell } from '@/components/page-shell'

import { ItemsPageContainer } from '../_containers/items/ItemsPageContainer'

type Props = {
  params: Promise<{ workspaceId: string }>
  searchParams: Promise<Record<string, string | string[] | undefined>>
}

export default async function ItemsPage({ params, searchParams }: Props) {
  // 1. Route input — params and searchParams are Promises (Next.js 15+); a repeated key arrives as an array.
  const { workspaceId } = await params
  const search = await searchParams
  const query = typeof search.q === 'string' ? search.q : ''

  // 2. Guards — they redirect or throw before any data work.
  const session = await getSession()
  if (!session) redirect('/login')
  if (!session.permissions.includes('items:read')) redirect('/')

  // 3. Initial data — awaited on the server, in parallel; never fetched again on the client.
  //    Actions return a discriminated result: { ok: true, data } | { ok: false, error }.
  const [items, settings] = await Promise.all([getItems(workspaceId), getSettings(workspaceId)])
  if (!items.ok && items.error.code === 'NOT_FOUND') notFound()
  const loadError = !items.ok ? items.error : !settings.ok ? settings.error : null

  // 4. Chrome on the server; ONE client container as the body.
  return (
    <PageShell
      breadcrumb={[{ label: 'Workspaces', href: '/workspaces' }, { label: session.workspaceName }]}
      title="Items"
      description="Everything in this workspace."
      notice={loadError ? { tone: 'danger', title: 'Could not load this page', message: loadError.message } : undefined}
      actions={<NewItemButton workspaceId={workspaceId} />} /* a self-contained client island */
    >
      <ItemsPageContainer
        initialItems={items.ok ? items.data : []}
        initialSettings={settings.ok ? settings.data : undefined}
        query={query /* filters live in the URL, not in container state */}
        canCreate={session.permissions.includes('items:create')}
      />
    </PageShell>
  )
}
