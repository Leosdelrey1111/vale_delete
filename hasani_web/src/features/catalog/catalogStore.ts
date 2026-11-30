import { create } from 'zustand';
import { config } from '../../core/config';
import { userMessage } from '../../core/errors';
import { catalogService } from '../../data/catalogService';
import type { Product } from '../../domain/types';

interface CatalogState {
  items: Product[];
  status: 'idle' | 'loading' | 'ready' | 'error';
  error: string | null;
  loadedAt: number;
  load: (force?: boolean) => Promise<void>;
  reset: () => void;
}

let inflight: Promise<void> | null = null;

export const useCatalogStore = create<CatalogState>((set, get) => ({
  items: [],
  status: 'idle',
  error: null,
  loadedAt: 0,

  load(force = false) {
    const { status, loadedAt } = get();
    if (!force && status === 'ready' && Date.now() - loadedAt < config.catalogCacheMs) return Promise.resolve();
    if (inflight) return inflight;
    set({ status: 'loading', error: null });
    inflight = catalogService
      .list()
      .then((items) => set({ items, status: 'ready', loadedAt: Date.now() }))
      .catch((e) => set({ status: 'error', error: userMessage(e) }))
      .finally(() => {
        inflight = null;
      });
    return inflight;
  },

  reset: () => set({ items: [], status: 'idle', error: null, loadedAt: 0 }),
}));
