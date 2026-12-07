import { Controller } from '@hotwired/stimulus';

export default class extends Controller {
  static targets = ['list', 'tab', 'panel'];

  declare readonly listTarget: HTMLElement;
  declare readonly tabTargets: HTMLButtonElement[];
  declare readonly panelTargets: HTMLElement[];

  connect(): void {
    this.scrollToCurrent();
  }

  select(event: Event): void {
    this.activate(event.currentTarget as HTMLButtonElement);
  }

  navigate(event: KeyboardEvent): void {
    if (event.altKey || event.ctrlKey || event.metaKey || event.shiftKey)
      return;

    const tabs = this.tabTargets;
    const index = tabs.indexOf(event.currentTarget as HTMLButtonElement);
    let nextIndex: number;

    switch (event.key) {
      case 'ArrowLeft':
        nextIndex = (index + tabs.length - 1) % tabs.length;
        break;
      case 'ArrowRight':
        nextIndex = (index + 1) % tabs.length;
        break;
      case 'Home':
        nextIndex = 0;
        break;
      case 'End':
        nextIndex = tabs.length - 1;
        break;
      default:
        return;
    }

    const nextTab = tabs[nextIndex];
    if (!nextTab) return;

    event.preventDefault();
    this.activate(nextTab);
    nextTab.focus();
  }

  private scrollToCurrent(): void {
    const current = this.listTarget.querySelector<HTMLElement>(
      '[aria-current="page"], [aria-selected="true"]',
    );
    if (!current) return;

    const offset =
      current.getBoundingClientRect().left -
      this.listTarget.getBoundingClientRect().left;
    this.listTarget.scrollLeft +=
      offset - (this.listTarget.clientWidth - current.offsetWidth) / 2;
  }

  private activate(selectedTab: HTMLButtonElement): void {
    const selectedPanelId = selectedTab.getAttribute('aria-controls');

    this.tabTargets.forEach((tab) => {
      const selected = tab === selectedTab;
      tab.setAttribute('aria-selected', String(selected));
      tab.tabIndex = selected ? 0 : -1;
    });
    this.panelTargets.forEach((panel) => {
      panel.hidden = panel.id !== selectedPanelId;
    });
  }
}
