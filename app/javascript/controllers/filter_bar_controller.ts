import { Controller } from '@hotwired/stimulus';

export default class extends Controller {
  static targets = ['toggle', 'dropdown'];

  declare readonly toggleTarget: HTMLButtonElement;
  declare readonly hasToggleTarget: boolean;
  declare readonly dropdownTargets: HTMLElement[];

  connect() {
    // Turbo can restore a cached page after following the Adjust link.
    if (window.location.hash === '#adjust-anchor') this.expand();
  }

  closeDropdowns() {
    this.dropdownTargets.forEach((dropdown) => {
      dropdown.hidePopover();
    });
  }

  expand() {
    if (this.hasToggleTarget) {
      this.toggleTarget.setAttribute('aria-expanded', 'true');
    }
  }
}
