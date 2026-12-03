import { useState } from 'react';
import { MapPin, Scissors, ArrowUpRight, CheckCircle2 } from 'lucide-react';

const SPECIALTIES = ['Todas', 'Mezclilla', 'Patchwork', 'Sastrería'];

const WORKSHOPS = [
  {
    id: 'ws-01',
    name: 'Taller de Confección El Hilván',
    zone: 'Zona Centro · 1.2 km',
    specialty: 'Mezclilla',
    turnaround: '3–5 días hábiles',
    available: true,
    note: 'Especialistas en mezclilla pesada, refuerzo de costuras y reemplazo de paneles.',
  },
  {
    id: 'ws-02',
    name: 'Atelier Puntada Abierta',
    zone: 'Barrio Norte · 2.4 km',
    specialty: 'Patchwork',
    turnaround: '4–6 días hábiles',
    available: true,
    note: 'Ensamble de retazos, zurcido visible y aprovechamiento de mermas textiles.',
  },
  {
    id: 'ws-03',
    name: 'Sastrería Moderna del Bajío',
    zone: 'Col. Jardines · 3.1 km',
    specialty: 'Sastrería',
    turnaround: '5–7 días hábiles',
    available: false,
    note: 'Transformación de sacos, ajustes estructurales y entalle a medida.',
  },
];

export default function Workshops() {
  const [selectedSpecialty, setSelectedSpecialty] = useState('Todas');

  const filteredWorkshops =
    selectedSpecialty === 'Todas'
      ? WORKSHOPS
      : WORKSHOPS.filter((ws) => ws.specialty === selectedSpecialty);

  return (
    <section
      id="talleres"
      className="max-w-7xl mx-auto px-6 sm:px-8 py-20 lg:py-24 border-b border-[#1F1B16]/8"
    >
      <div className="grid grid-cols-1 lg:grid-cols-12 gap-12 lg:gap-16 items-start">
        {/* Columna izquierda: Propuesta para creadores y talleres */}
        <div className="lg:col-span-5 space-y-6">
          <p className="text-[13px] text-[#7B7266]">Red de confección local</p>

          <h2 className="text-[32px] sm:text-[40px] font-normal tracking-[-0.02em] leading-[1.1] text-[#1F1B16]">
            Si no tienes máquina de coser,{' '}
            <span className="font-serif text-[#5E554A]">
              un taller cercano lo hace por ti
            </span>
          </h2>

          <p className="text-[15px] leading-[24px] text-[#5E554A]">
            Cada patrón generado en HoloWear incluye las medidas exactas de corte y
            aprovechamiento de retazos. Envía la ficha técnica a un taller verificado de
            tu ciudad y sigue cada etapa desde la app.
          </p>

          {/* Lista de pasos operativos */}
          <ul className="space-y-3 pt-2 text-[14px] text-[#1F1B16]">
            <li className="flex items-start gap-2.5">
              <CheckCircle2 className="w-4 h-4 stroke-[1.5] text-[#15803D] shrink-0 mt-1" />
              <span>Cotización previa antes de entregar tu prenda física</span>
            </li>
            <li className="flex items-start gap-2.5">
              <CheckCircle2 className="w-4 h-4 stroke-[1.5] text-[#15803D] shrink-0 mt-1" />
              <span>Seguimiento en vivo: en corte, confección y listo para entrega</span>
            </li>
            <li className="flex items-start gap-2.5">
              <CheckCircle2 className="w-4 h-4 stroke-[1.5] text-[#15803D] shrink-0 mt-1" />
              <span>Pasaporte Digital QR con el registro del taller autor</span>
            </li>
          </ul>

          {/* Llamado a talleres independientes (B2B) */}
          <div className="pt-4">
            <div className="p-5 rounded-xl bg-[#FDFBF7] border border-dashed border-[#1F1B16]/20 space-y-3">
              <p className="text-[14px] font-medium text-[#1F1B16]">
                ¿Tienes un taller de costura o sastrería?
              </p>
              <p className="text-[13px] leading-[20px] text-[#5E554A]">
                Recibe pedidos con patrones listos para cortar y gestiona tus entregas
                sin intermediarios.
              </p>
              <a
                href="#descargar"
                className="inline-flex items-center gap-1.5 text-[13px] font-medium text-[#1D4ED8] hover:text-[#1F1B16] transition-atelier"
              >
                <span>Registrar mi taller en la app</span>
                <ArrowUpRight className="w-4 h-4 stroke-[1.5]" />
              </a>
            </div>
          </div>
        </div>

        {/* Columna derecha: Explorador interactivo de talleres */}
        <div className="lg:col-span-7 space-y-6">
          {/* Filtro por especialidad */}
          <div className="flex flex-wrap items-center justify-between gap-4">
            <span className="text-[12px] text-[#7B7266]">
              Vista previa del directorio en app
            </span>

            <div className="flex flex-wrap items-center gap-2">
              {SPECIALTIES.map((spec) => {
                const isActive = selectedSpecialty === spec;
                return (
                  <button
                    key={spec}
                    type="button"
                    onClick={() => setSelectedSpecialty(spec)}
                    className={`h-8 px-3.5 rounded-lg text-[12px] font-medium transition-atelier cursor-pointer ${
                      isActive
                        ? 'bg-[#1F1B16] text-[#FDFBF7]'
                        : 'bg-[#EFE9DF] hover:bg-[#E5DDD0] text-[#5E554A] border border-[#1F1B16]/8'
                    }`}
                  >
                    {spec}
                  </button>
                );
              })}
            </div>
          </div>

          {/* Tarjetas de talleres */}
          <div className="space-y-4">
            {filteredWorkshops.map((ws) => (
              <div
                key={ws.id}
                className="p-6 rounded-2xl bg-[#FDFBF7] border border-[#1F1B16]/8 flex flex-col sm:flex-row sm:items-center justify-between gap-4"
              >
                <div className="space-y-2 max-w-lg">
                  <div className="flex flex-wrap items-center gap-2.5 text-[12px]">
                    <span className="inline-flex items-center gap-1 text-[#5E554A]">
                      <MapPin className="w-3.5 h-3.5 stroke-[1.5]" />
                      {ws.zone}
                    </span>
                    <span className="text-[#1F1B16]/20">•</span>
                    <span className="inline-flex items-center gap-1 text-[#5E554A]">
                      <Scissors className="w-3.5 h-3.5 stroke-[1.5]" />
                      {ws.specialty}
                    </span>
                  </div>

                  <h3 className="text-[17px] font-medium text-[#1F1B16]">
                    {ws.name}
                  </h3>

                  <p className="text-[14px] leading-[21px] text-[#5E554A]">
                    {ws.note}
                  </p>
                </div>

                {/* Estado y tiempo estimado */}
                <div className="sm:text-right shrink-0 flex sm:flex-col items-center sm:items-end justify-between gap-2 pt-3 sm:pt-0 border-t sm:border-t-0 border-[#1F1B16]/8">
                  <span
                    className={`inline-flex items-center gap-1.5 px-2.5 py-1 rounded-md text-[12px] font-medium ${
                      ws.available
                        ? 'bg-[#15803D]/10 text-[#15803D]'
                        : 'bg-[#EFE9DF] text-[#7B7266]'
                    }`}
                  >
                    <span
                      className={`w-1.5 h-1.5 rounded-full ${
                        ws.available ? 'bg-[#15803D]' : 'bg-[#7B7266]'
                      }`}
                    />
                    {ws.available ? 'Recibiendo pedidos' : 'Agenda llena'}
                  </span>

                  <span className="text-[12px] text-[#7B7266] tabular-nums">
                    Entrega: {ws.turnaround}
                  </span>
                </div>
              </div>
            ))}
          </div>
        </div>
      </div>
    </section>
  );
}