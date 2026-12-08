import React, { useMemo, useState } from 'react';
import { Film, Heart, Search, Trash2, Tv, X } from 'lucide-react';
import { inferredContentKind, normalizedBookmarkKey } from '../../config/cinemaConstants';
import type { BookmarkItem } from '../../data/userPreferencesRepository';

type MyListFilter = 'all' | 'movies' | 'series';

interface BookmarksSheetProps {
  bookmarks: BookmarkItem[];
  onDismiss: () => void;
  onSelectBookmark: (item: BookmarkItem) => void;
  onRemoveBookmark: (item: BookmarkItem) => void;
}

export const BookmarksSheet: React.FC<BookmarksSheetProps> = ({
  bookmarks,
  onDismiss,
  onSelectBookmark,
  onRemoveBookmark,
}) => {
  const [selectedFilter, setSelectedFilter] = useState<MyListFilter>('all');
  const [searchText, setSearchText] = useState('');

  const filteredBookmarks = useMemo(() => {
    const trimmed = searchText.trim().toLowerCase();
    return bookmarks.filter((item) => {
      const kind = item.contentKind ?? inferredContentKind(item.url);
      const matchesFilter =
        selectedFilter === 'all' ||
        (selectedFilter === 'movies' && kind === 'movie') ||
        (selectedFilter === 'series' && kind === 'series');
      const matchesSearch =
        !trimmed ||
        item.title.toLowerCase().includes(trimmed) ||
        item.url.toLowerCase().includes(trimmed);
      return matchesFilter && matchesSearch;
    });
  }, [bookmarks, searchText, selectedFilter]);

  return (
    <div className="sheet-inner">
      {/* Header */}
      <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
        <Heart size={19} color="#E50914" fill="#E50914" />
        <h2 className="font-outfit" style={{ margin: 0, fontSize: 20, fontWeight: 700, color: '#FFFFFF' }}>
          Minha Lista
        </h2>

        {bookmarks.length > 0 && (
          <span
            style={{
              fontSize: 11,
              fontWeight: 700,
              color: '#FFFFFF',
              padding: '3px 8px',
              borderRadius: 999,
              background: '#E50914',
            }}
          >
            {bookmarks.length}
          </span>
        )}

        <div style={{ flex: 1 }} />

        <button
          type="button"
          className="circle-close-btn"
          onClick={onDismiss}
          aria-label="Fechar Minha Lista"
        >
          <X size={15} strokeWidth={2.5} />
        </button>
      </div>

      {bookmarks.length > 0 && (
        <>
          <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
            {(
              [
                { id: 'all', label: 'Todos' },
                { id: 'movies', label: 'Filmes' },
                { id: 'series', label: 'Séries' },
              ] as const
            ).map((filter) => {
              const isSelected = selectedFilter === filter.id;
              return (
                <button
                  key={filter.id}
                  type="button"
                  onClick={() => setSelectedFilter(filter.id)}
                  style={{
                    minHeight: 36,
                    padding: '0 12px',
                    borderRadius: 999,
                    fontSize: 12,
                    fontWeight: isSelected ? 700 : 500,
                    color: isSelected ? '#FFFFFF' : '#B3B3B3',
                    background: isSelected ? '#E50914' : '#181818',
                    border: `1px solid ${isSelected ? '#E50914' : '#222222'}`,
                  }}
                >
                  {filter.label}
                </button>
              );
            })}
          </div>

          {bookmarks.length >= 4 && (
            <div
              style={{
                display: 'flex',
                alignItems: 'center',
                gap: 8,
                padding: '0 12px',
                height: 40,
                background: '#181818',
                borderRadius: 12,
                border: '1px solid #222222',
              }}
            >
              <Search size={14} color="#B3B3B3" />
              <input
                type="text"
                value={searchText}
                onChange={(e) => setSearchText(e.target.value)}
                placeholder="Buscar na Minha Lista..."
                className="auth-input"
                style={{ fontSize: 13 }}
              />
              {searchText && (
                <button
                  type="button"
                  onClick={() => setSearchText('')}
                  style={{ color: '#B3B3B3' }}
                  aria-label="Limpar busca"
                >
                  <X size={14} />
                </button>
              )}
            </div>
          )}
        </>
      )}

      {bookmarks.length === 0 ? (
        <div
          className="sheet-card-lg"
          style={{
            padding: 24,
            display: 'flex',
            flexDirection: 'column',
            alignItems: 'center',
            gap: 12,
            textAlign: 'center',
          }}
        >
          <div className="error-icon-circle">
            <Heart size={22} color="#FF3B45" />
          </div>
          <div className="font-outfit" style={{ fontSize: 16, fontWeight: 600, color: '#FFFFFF' }}>
            Sua Minha Lista está vazia
          </div>
          <p style={{ margin: 0, fontSize: 13, color: '#B3B3B3', lineHeight: 1.45 }}>
            Abra qualquer filme ou série e toque no botão Favoritar para salvar aqui e assistir quando quiser.
          </p>
        </div>
      ) : filteredBookmarks.length === 0 ? (
        <div
          className="sheet-card-lg"
          style={{ padding: 24, textAlign: 'center', fontSize: 13, fontWeight: 500, color: '#B3B3B3' }}
        >
          Nenhum título encontrado neste filtro.
        </div>
      ) : (
        <div style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
          {filteredBookmarks.map((item) => {
            const isSeries = (item.contentKind ?? inferredContentKind(item.url)) === 'series';
            return (
              <div
                key={normalizedBookmarkKey(item.url)}
                className="sheet-card"
                style={{
                  display: 'flex',
                  alignItems: 'center',
                  gap: 12,
                  padding: '10px 6px 10px 12px',
                }}
              >
                <button
                  type="button"
                  onClick={() => onSelectBookmark(item)}
                  style={{
                    flex: 1,
                    minWidth: 0,
                    display: 'flex',
                    alignItems: 'center',
                    gap: 12,
                    textAlign: 'left',
                  }}
                >
                  <div
                    style={{
                      width: 42,
                      height: 42,
                      borderRadius: 10,
                      background: '#2B070A',
                      display: 'flex',
                      alignItems: 'center',
                      justifyContent: 'center',
                      flexShrink: 0,
                    }}
                  >
                    {isSeries ? (
                      <Tv size={18} color="#FF3B45" />
                    ) : (
                      <Film size={18} color="#FF3B45" />
                    )}
                  </div>

                  <div style={{ flex: 1, minWidth: 0, display: 'flex', flexDirection: 'column', gap: 4 }}>
                    <div style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
                      <span
                        style={{
                          fontSize: 9,
                          fontWeight: 700,
                          letterSpacing: 0.6,
                          color: '#FF3B45',
                          padding: '2px 6px',
                          background: '#2B070A',
                          borderRadius: 999,
                          flexShrink: 0,
                        }}
                      >
                        {isSeries ? 'SÉRIE' : 'FILME'}
                      </span>
                      <span
                        className="font-outfit"
                        style={{
                          fontSize: 14,
                          fontWeight: 600,
                          color: '#FFFFFF',
                          whiteSpace: 'nowrap',
                          overflow: 'hidden',
                          textOverflow: 'ellipsis',
                        }}
                      >
                        {item.title}
                      </span>
                    </div>
                    <div
                      style={{
                        fontSize: 11,
                        color: '#B3B3B3',
                        whiteSpace: 'nowrap',
                        overflow: 'hidden',
                        textOverflow: 'ellipsis',
                      }}
                    >
                      {item.url}
                    </div>
                  </div>
                </button>

                <button
                  type="button"
                  onClick={() => onRemoveBookmark(item)}
                  aria-label={`Remover ${item.title} da Minha Lista`}
                  style={{
                    width: 44,
                    height: 44,
                    display: 'inline-flex',
                    alignItems: 'center',
                    justifyContent: 'center',
                    color: '#B3B3B3',
                    flexShrink: 0,
                  }}
                >
                  <Trash2 size={16} />
                </button>
              </div>
            );
          })}
        </div>
      )}
    </div>
  );
};
