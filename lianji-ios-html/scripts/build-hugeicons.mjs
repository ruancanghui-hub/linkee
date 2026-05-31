/**
 * 从 @hugeicons/core-free-icons 生成浏览器可用的图标 bundle
 * 运行: node scripts/build-hugeicons.mjs
 */
import { writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

import {
  Search01Icon,
  QrCodeIcon,
  GridViewIcon,
  PlayCircleIcon,
  BookOpen01Icon,
  Hamburger01Icon,
  SlidersHorizontalIcon,
  Clock01Icon,
  FireIcon,
  Archive01Icon,
  Edit02Icon,
  ArrowRight01Icon,
  ChartLineData01Icon,
  FavouriteIcon,
  RefreshIcon,
  Tick01Icon,
  MoreHorizontalIcon,
  SparklesIcon,
  Delete02Icon,
  FilterIcon,
  GlobeIcon,
  Image01Icon,
  Bookmark01Icon,
  Calendar03Icon,
  SecurityLockIcon,
  BrushCleaningIcon,
  Share01Icon,
  Shirt01Icon,
  InformationCircleIcon,
  PencilEdit01Icon,
  PieChartIcon,
  Timer01Icon,
  UserCircleIcon,
  FolderArchiveIcon,
  Airplane01Icon,
  LaptopIcon,
  MagicWand01Icon,
  CheckmarkCircle02Icon,
} from "@hugeicons/core-free-icons";

const __dirname = dirname(fileURLToPath(import.meta.url));
const outFile = join(__dirname, "../assets/hugeicons-bundle.js");

const ICONS = {
  search: Search01Icon,
  scan: QrCodeIcon,
  grid: GridViewIcon,
  play: PlayCircleIcon,
  book: BookOpen01Icon,
  burger: Hamburger01Icon,
  sliders: SlidersHorizontalIcon,
  clock: Clock01Icon,
  "clock-fill": Clock01Icon,
  fire: FireIcon,
  archive: Archive01Icon,
  edit: Edit02Icon,
  chevron: ArrowRight01Icon,
  chart: ChartLineData01Icon,
  "book-fill": BookOpen01Icon,
  heart: FavouriteIcon,
  refresh: RefreshIcon,
  check: Tick01Icon,
  more: MoreHorizontalIcon,
  sparkles: SparklesIcon,
  trash: Delete02Icon,
  filter: FilterIcon,
  globe: GlobeIcon,
  image: Image01Icon,
  bookmark: Bookmark01Icon,
  calendar: Calendar03Icon,
  shield: SecurityLockIcon,
  clean: BrushCleaningIcon,
  share: Share01Icon,
  shirt: Shirt01Icon,
  info: InformationCircleIcon,
  pencil: PencilEdit01Icon,
  "pie-chart": PieChartIcon,
  timer: Timer01Icon,
  user: UserCircleIcon,
  "folder-star": FolderArchiveIcon,
  plane: Airplane01Icon,
  laptop: LaptopIcon,
  wand: MagicWand01Icon,
  "check-circle": CheckmarkCircle02Icon,
  star: FavouriteIcon,
};

const bundle = `/* Hugeicons bundle — 自动生成，请勿手改 */
window.HGI = (() => {
  const icons = ${JSON.stringify(ICONS)};

  function render(name, className = "hgi") {
    const paths = icons[name];
    if (!paths) return "";
    const inner = paths
      .map(([tag, attrs]) => {
        const parts = Object.entries(attrs)
          .filter(([k]) => k !== "key")
          .map(([k, v]) => \`\${k}="\${v}"\`)
          .join(" ");
        return \`<\${tag} \${parts}/>\`;
      })
      .join("");
    return \`<svg class="\${className}" viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg" aria-hidden="true">\${inner}</svg>\`;
  }

  function mount(root = document) {
    root.querySelectorAll("[data-hgi]").forEach((node) => {
      const name = node.dataset.hgi;
      const variant = node.dataset.hgiVariant || "";
      const cls = variant ? \`hgi hgi-\${variant}\` : "hgi";
      node.innerHTML = render(name, cls);
    });
  }

  return { icons, render, mount };
})();
`;

writeFileSync(outFile, bundle, "utf8");
console.log(`Wrote ${outFile} (${Object.keys(ICONS).length} icons)`);
