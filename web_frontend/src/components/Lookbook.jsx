import { useState } from 'react';
import { ArrowUpRight, Scissors, Check } from 'lucide-react';
import jacketBefore from '../assets/jacket-before.jpg';
import jacketAfter from '../assets/jacket-after.jpg';

const CATEGORIES = ['Todas', 'Mezclilla', 'Algodón', 'Sastrería'];

const LOOKBOOK_ITEMS = [
  {
    id: 'piece-01',
    title: 'Chaqueta denim con paneles de lino',
    category: 'Mezclilla',
    workshop: 'Atelier Norte · 1.2 km',
    recycledPct: '85%',
    waterSaved: '2,100 L',
    threadColor: '#1D4ED8',
    beforeImg: jacketBefore,
    afterImg: jacketAfter,
    notes: 'Reemplazo de puños desgastados e inserto frontal en lino crudo.',
  },
  {
    id: 'piece-02',
    title: 'Sobrecamisa patchwork de retazos',
    category: 'Algodón',
    workshop: 'Taller Hilo Vivo · 2.4 km',
    recycledPct: '92%',
    waterSaved: '1,850 L',
    threadColor: '#15803D',
    beforeImg: jacketBefore,
    afterImg: jacketAfter,
    notes: 'Unión de tres camisas oxford con pespunte reforzado y bolsillo utilitario.',
  },
  {
    id: 'piece-03',
    title: 'Chaleco estructurado de corte sastre',
    category: 'Sastrería',
    workshop: 'Estudio Costura Sur · 3.1 km',
    recycledPct: '78%',
    waterSaved: '1,620 L',
    threadColor: '#DC2626',
    beforeImg: jacketBefore,
    afterImg: jacketAfter,
    notes: 'Transformación de saco oversize mediante pinzas traseras y ajuste de sisa.',
  },
];

export default function Lookbook() {
  const [selectedCategory, setSelectedCategory] = useState('Todas');
  const [previewOriginal, setPreviewOriginal] = useState({});

  const filteredItems =
    selectedCategory === 'Todas'
      ? LOOKBOOK_ITEMS
      : LOOKBOOK_ITEMS.filter((item) => item.category === selectedCategory);

  const toggleState = (id) => {
    setPreviewOriginal((prev) => ({ ...prev, [id]: !prev[id] }));
  };

  return (
    <section
      id="lookbook"
      className="max-w-7xl mx-auto px-6 sm:px-8 py-20 lg:py-24 border-b border-[#1F1B16]/8"
    >
      {/* Cabecera de sección */}
      <div className="flex flex-col md:flex-row md:items-end justify-between gap-6 mb-12">
        <div className="space-y-3">
          <p className="text-[13px] text-[#7B7266]">Catálogo verificado</p>
          <h2 className="text-[32px] sm:text-[40px] font-normal tracking-[-0.02em] leading-[1.1] text-[#1F1B16]">
            Piezas transformadas en{' '}
            <span className="font-serif text-[#5E554A]">talleres locales</span>
          </h2>
        </div>

        {/* Filtros por material */}
        <div className="flex flex-wrap items-center gap-2">
          {CATEGORIES.map((category) => {
            const isActive = selectedCategory === category;
            return (
              <button
                key={category}
                type="button"
                onClick={() => setSelectedCategory(category)}
                className={`h-9 px-4 rounded-lg text-[13px] font-medium transition-atelier cursor-pointer ${
                  isActive
                    ? 'bg-[#1F1B16] text-[#FDFBF7]'
                    : 'bg-[#EFE9DF] hover:bg-[#E5DDD0] text-[#5E554A] border border-[#1F1B16]/8'
                }`}
              >
                {category}
              </button>
            );
          })}
        </div>
      </div>

      {/* Cuadrícula de piezas */}
      <div className="grid grid-cols-1 md:grid-cols-3 gap-8">
        {filteredItems.map((item) => {
          const showingBefore = !!previewOriginal[item.id];

          return (
            <article
              key={item.id}
              className="group bg-[#FDFBF7] rounded-2xl border border-[#1F1B16]/8 overflow-hidden flex flex-col justify-between"
            >
              <div>
                {/* Imagen con conmutador Antes / Después */}
                <div className="relative aspect-[4/5] bg-[#EFE9DF] overflow-hidden">
                  <img
                    src={showingBefore ? item.beforeImg : item.afterImg}
                    alt={item.title}
                    className={`w-full h-full object-cover transition-atelier ${
                      showingBefore ? 'grayscale contrast-95' : ''
                    }`}
                  />

                  {/* Etiqueta de estado */}
                  <div className="absolute top-3 left-3 bg-[#FDFBF7]/92 backdrop-blur-sm text-[#1F1B16] border border-[#1F1B16]/8 text-[12px] font-medium px-2.5 py-1 rounded-md inline-flex items-center gap-1.5">
                    {showingBefore ? (
                      <span>Prenda original</span>
                    ) : (
                      <>
                        <Check className="w-3.5 h-3.5 stroke-[1.5] text-[#15803D]" />
                        <span>Resultado final</span>
                      </>
                    )}
                  </div>

                  {/* Botón táctil para alternar vista */}
                  <button
                    type="button"
                    onClick={() => toggleState(item.id)}
                    className="absolute bottom-3 right-3 h-8 px-3 rounded-md bg-[#1F1B16]/88 hover:bg-[#1F1B16] text-[#FDFBF7] text-[12px] font-medium transition-atelier cursor-pointer inline-flex items-center gap-1.5"
                  >
                    <Scissors className="w-3.5 h-3.5 stroke-[1.5] text-[#EFE9DF]" />
                    <span>{showingBefore ? 'Ver resultado' : 'Ver original'}</span>
                  </button>
                </div>

                {/* Ficha técnica de la prenda */}
                <div className="p-6 space-y-3">
                  <div className="flex items-center justify-between text-[12px] text-[#7B7266]">
                    <span>{item.workshop}</span>
                    <span
                      className="w-2.5 h-2.5 rounded-full"
                      style={{ backgroundColor: item.threadColor }}
                      title="Color de puntada aplicado"
                    />
                  </div>

                  <h3 className="text-[18px] font-medium text-[#1F1B16] leading-snug">
                    {item.title}
                  </h3>

                  <p className="text-[14px] leading-[22px] text-[#5E554A]">
                    {item.notes}
                  </p>
                </div>
              </div>

              {/* Pie de métricas con puntada discontinua */}
              <div className="px-6 py-4 border-t border-dashed border-[#1F1B16]/15 flex items-center justify-between text-[13px] tabular-nums">
                <div className="flex items-center gap-4">
                  <div>
                    <span className="text-[#7B7266] block text-[11px]">Tela rescatada</span>
                    <span className="font-medium text-[#1F1B16]">{item.recycledPct}</span>
                  </div>
                  <div>
                    <span className="text-[#7B7266] block text-[11px]">Agua ahorrada</span>
                    <span className="font-medium text-[#1F1B16]">{item.waterSaved}</span>
                  </div>
                </div>

                <a
                  href="#descargar"
                  className="text-[#1F1B16] hover:text-[#5E554A] font-medium inline-flex items-center gap-1 transition-atelier"
                >
                  <span>Probar patrón</span>
                  <ArrowUpRight className="w-4 h-4 stroke-[1.5]" />
                </a>
              </div>
            </article>
          );
        })}
      </div>
    </section>
  );
}