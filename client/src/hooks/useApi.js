export async function api(path, options = {}) {
  const { headers: customHeaders, ...fetchOptions } = options
  const res = await fetch(path, {
    headers: { 'Content-Type': 'application/json', ...customHeaders },
    credentials: 'include',
    ...fetchOptions,
  })
  if (res.status === 204) return null
  const data = await res.json()
  if (!res.ok) throw Object.assign(new Error(`API error ${res.status}`), { status: res.status, body: data })
  return data
}

export function useApi() {
  return api
}
