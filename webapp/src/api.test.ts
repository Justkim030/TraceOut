import { beforeEach, describe, expect, it, vi } from "vitest";
import { clearTokens, request, saveTokens } from "./api";

describe("API client", () => {
  beforeEach(() => {
    clearTokens();
    vi.restoreAllMocks();
  });

  it("refreshes an expired access token once and retries with the new token", async () => {
    saveTokens("expired-access", "valid-refresh");
    const fetchMock = vi.fn()
      .mockResolvedValueOnce(new Response(JSON.stringify({ detail: "Expired" }), { status: 401 }))
      .mockResolvedValueOnce(new Response(JSON.stringify({ access: "fresh-access", refresh: "rotated-refresh" })))
      .mockResolvedValueOnce(new Response(JSON.stringify({ id: 8 })));
    vi.stubGlobal("fetch", fetchMock);

    await expect(request<{ id: number }>("/users/me/")).resolves.toEqual({ id: 8 });

    expect(fetchMock).toHaveBeenCalledTimes(3);
    expect(fetchMock.mock.calls[0][1]?.headers).toBeInstanceOf(Headers);
    expect(new Headers(fetchMock.mock.calls[2][1]?.headers).get("Authorization")).toBe("Bearer fresh-access");
    expect(sessionStorage.getItem("staynest.refresh")).toBe("rotated-refresh");
  });

  it("returns structured API errors instead of hiding them", async () => {
    vi.stubGlobal("fetch", vi.fn().mockResolvedValue(
      new Response(JSON.stringify({ detail: "Access denied" }), { status: 403 }),
    ));

    await expect(request("/houses/")).rejects.toMatchObject({
      message: "Access denied",
      status: 403,
    });
  });
});
