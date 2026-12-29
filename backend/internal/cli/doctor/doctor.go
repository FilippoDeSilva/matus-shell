package doctor

import (
	_ "embed"
	"encoding/json"
	"fmt"
	"net"
	"os"
	"os/exec"
	"os/user"
	"path/filepath"
	"regexp"
	"sort"
	"strings"
	"time"

	"github.com/BurntSushi/toml"
	"matus/internal/cli/dots"
	"matus/internal/cli/hostenv"
	"matus/internal/cli/tui"
)

// RuntimeInfo holds daemon/runtime state injected from cmd/matus so
// internal/cli/doctor stays decoupled from daemon subsystems.
type RuntimeInfo struct {
	QSTargetArgs []string
	Running      bool
	PID          int
	SocketPath   string
}

// Options configures doctor.Execute.
type Options struct {
	Version     string
	RuntimeInfo func() RuntimeInfo
}

type checkStatus string

const (
	statusOK   checkStatus = "ok"
	statusWarn checkStatus = "warn"
	statusFail checkStatus = "fail"
)

type doctorCheck struct {
	Section string      `json:"section"`
	Name    string      `json:"name"`
	Status  checkStatus `json:"status"`
	Detail  string      `json:"detail,omitempty"`
	Hint    string      `json:"hint,omitempty"`
	Pkg     string      `json:"package,omitempty"`
	AUR     bool        `json:"aur,omitempty"`
}

type doctorReport struct {
	Distro          string        `json:"distro"`
	IsArch          bool          `json:"is_arch"`
	IsNixOS         bool          `json:"is_nixos,omitempty"`
	PackageManager  string        `json:"package_manager,omitempty"`
	HasPacman       bool          `json:"-"`
	AURHelper       string        `json:"aur_helper,omitempty"`
	Checks          []doctorCheck `json:"checks"`
	Passed          int           `json:"passed"`
	Warnings        int           `json:"warnings"`
	Failed          int           `json:"failed"`
	MissingPacman   []string      `json:"missing_pacman,omitempty"`
	MissingAUR      []string      `json:"missing_aur,omitempty"`
	InstallCommands []string      `json:"install_commands,omitempty"`
}

type pkgDepResult struct {
	check   doctorCheck
	missing bool
	skipped bool
}

type pkgDep struct {
	pkg        string
	aliases    []string
	bin        string
	binAliases []string
	aur        bool
	required   bool
	purpose    string
	nixHint    string
}

// depSpec is the TOML DTO for pkgDep; fields must be exported for toml.Decode.
type depSpec struct {
	Pkg        string   `toml:"pkg"`
	Aliases    []string `toml:"aliases"`
	Bin        string   `toml:"bin"`
	BinAliases []string `toml:"bin_aliases"`
	AUR        bool     `toml:"aur"`
	Required   bool     `toml:"required"`
	Purpose    string   `toml:"purpose"`
	NixHint    string   `toml:"nix_hint"`
}

//go:embed deps.toml
var depsTOML string

type depManifest struct {
	Core    []depSpec `toml:"core"`
	Feature []depSpec `toml:"feature"`
	Theme   []depSpec `toml:"theme"`
}

var depsManifest = mustLoadDepManifest()

var corePkgDeps = toPkgDeps(depsManifest.Core)
var featurePkgDeps = toPkgDeps(depsManifest.Feature)
var themePkgDeps = toPkgDeps(depsManifest.Theme)

var depPkgNamePattern = regexp.MustCompile(`^[A-Za-z0-9][A-Za-z0-9+._@-]*$`)

func mustLoadDepManifest() depManifest {
	var m depManifest
	if _, err := toml.Decode(depsTOML, &m); err != nil {
		panic(fmt.Sprintf("doctor: invalid deps.toml: %v", err))
	}
	for section, deps := range map[string][]depSpec{"core": m.Core, "feature": m.Feature, "theme": m.Theme} {
		for i, dep := range deps {
			if dep.Pkg == "" {
				panic(fmt.Sprintf("doctor: deps.toml %s[%d] missing pkg", section, i))
			}
			if !depPkgNamePattern.MatchString(dep.Pkg) {
				panic(fmt.Sprintf("doctor: deps.toml %s[%d] invalid pkg %q", section, i, dep.Pkg))
			}
		}
	}
	return m
}

func toPkgDeps(in []depSpec) []pkgDep {
	out := make([]pkgDep, len(in))
	for i, d := range in {
		out[i] = pkgDep{
			pkg:        d.Pkg,
			aliases:    d.Aliases,
			bin:        d.Bin,
			binAliases: d.BinAliases,
			aur:        d.AUR,
			required:   d.Required,
			purpose:    d.Purpose,
			nixHint:    d.NixHint,
		}
	}
	return out
}

func Execute(args []string, opts Options) int {
	var jsonOut bool
	var noColor bool

	for _, a := range args {
		switch a {
		case "--json":
			jsonOut = true
		case "--no-color":
			noColor = true
		default:
			fmt.Fprintf(os.Stderr, "matus doctor: unknown flag %q\nRun 'matus doctor --help' for usage.\n", a)
			return 2
		}
	}

	run := func() doctorReport { return runDoctor(opts.RuntimeInfo) }
	useTUI := !jsonOut && !noColor && tui.ShouldUseColor(os.Stdout)
	var report doctorReport
	if useTUI {
		var cancelled bool
		report, cancelled = runDoctorScanTUI(opts.Version, run)
		if cancelled {
			return 130
		}
		fmt.Print(renderDoctorReportTUI(report))
	} else {
		report = run()
		if jsonOut {
			enc := json.NewEncoder(os.Stdout)
			enc.SetIndent("", "  ")
			_ = enc.Encode(report)
		} else {
			printDoctorReport(report, opts.Version)
		}
	}

	if report.Failed > 0 {
		return 1
	}
	return 0
}

func checkNixOSDconf(section string, lookPath func(string) (string, error)) *doctorCheck {
	if _, err := lookPath("dconf"); err == nil {
		return nil
	}
	return &doctorCheck{
		Section: section,
		Name:    "dconf",
		Status:  statusWarn,
		Detail:  "dconf not found in PATH",
		Hint:    "Enable programs.dconf.enable = true; in your NixOS config for live GTK/gsettings updates",
	}
}

// parseFontFamilies parses `fc-list : family` output into a lowercased set of family names.
func parseFontFamilies(output string) map[string]bool {
	families := map[string]bool{}
	for _, line := range strings.Split(output, "\n") {
		for _, part := range strings.Split(line, ",") {
			name := strings.ToLower(strings.TrimSpace(part))
			if name != "" {
				families[name] = true
			}
		}
	}
	return families
}

func isInGroup(groupName string) (bool, error) {
	u, err := user.Current()
	if err != nil {
		return false, err
	}
	gids, err := u.GroupIds()
	if err != nil {
		return false, err
	}
	for _, gid := range gids {
		if g, err := user.LookupGroupId(gid); err == nil && g.Name == groupName {
			return true, nil
		}
	}
	return false, nil
}

func qmlModuleSearchPaths(qmlImportPathEnv, home, qtpathsOut string) []string {
	var raw []string
	if qmlImportPathEnv != "" {
		raw = append(raw, strings.Split(qmlImportPathEnv, ":")...)
	}
	if home != "" {
		raw = append(raw, filepath.Join(home, ".local", "lib", "qt6", "qml"))
	}
	if p := strings.TrimSpace(qtpathsOut); p != "" {
		raw = append(raw, p)
	}
	raw = append(raw, "/usr/lib/qt6/qml", "/usr/lib64/qt6/qml")

	seen := make(map[string]bool, len(raw))
	out := make([]string, 0, len(raw))
	for _, p := range raw {
		p = strings.TrimSpace(p)
		if p == "" {
			continue
		}
		clean := filepath.Clean(p)
		if seen[clean] {
			continue
		}
		seen[clean] = true
		out = append(out, clean)
	}
	return out
}

func defaultQMLModuleSearchPaths() []string {
	home, _ := os.UserHomeDir()
	var qtpathsOut string
	if qtpaths, err := exec.LookPath("qtpaths6"); err == nil {
		if out, err := exec.Command(qtpaths, "--query", "QT_INSTALL_QML").Output(); err == nil {
			qtpathsOut = string(out)
		}
	}
	return qmlModuleSearchPaths(os.Getenv("QML_IMPORT_PATH"), home, qtpathsOut)
}

func findQMLModule(module string, searchPaths []string) (string, bool) {
	for _, dir := range searchPaths {
		qmldir := filepath.Join(dir, module, "qmldir")
		if info, err := os.Stat(qmldir); err == nil && !info.IsDir() {
			return qmldir, true
		}
	}
	return "", false
}

func lookPathDepBin(dep pkgDep) (string, bool) {
	if dep.bin != "" {
		if path, err := exec.LookPath(dep.bin); err == nil {
			return path, true
		}
	}
	for _, alt := range dep.binAliases {
		if path, err := exec.LookPath(alt); err == nil {
			return path, true
		}
	}
	return "", false
}

func checkPkgDep(section string, dep pkgDep, env *hostenv.Snapshot, qmlPaths []string) pkgDepResult {
	hasPacman := env != nil && env.HasPacman
	isNixOS := env != nil && env.IsNixOS
	if hasPacman {
		if matched, ver, ok := env.MatchPackage(dep.pkg, dep.aliases...); ok {
			detail := ver
			if matched != dep.pkg {
				detail = fmt.Sprintf("%s (%s)", ver, matched)
			}
			if dep.bin != "" || len(dep.binAliases) > 0 {
				if _, ok := lookPathDepBin(dep); !ok {
					return pkgDepResult{
						check: doctorCheck{
							Section: section,
							Name:    dep.pkg,
							Status:  statusWarn,
							Detail:  fmt.Sprintf("%s installed, but %q not in PATH", detail, dep.bin),
							Pkg:     dep.pkg,
							AUR:     dep.aur,
						},
					}
				}
			}
			return pkgDepResult{
				check: doctorCheck{
					Section: section,
					Name:    dep.pkg,
					Status:  statusOK,
					Detail:  detail,
					Pkg:     dep.pkg,
					AUR:     dep.aur,
				},
			}
		}
	}

	if dep.pkg == "qt6-m3shapes-git" {
		if qmldir, ok := findQMLModule("M3Shapes", qmlPaths); ok {
			detail := qmldir
			if hasPacman {
				detail = fmt.Sprintf("%s (manual QML module)", qmldir)
			}
			return pkgDepResult{
				check: doctorCheck{
					Section: section,
					Name:    dep.pkg,
					Status:  statusOK,
					Detail:  detail,
					Pkg:     dep.pkg,
					AUR:     dep.aur,
				},
			}
		}
		if !hasPacman {
			hint := "Build and install from source with 'make install-m3shapes'"
			if isNixOS {
				hint = "Use the matus-shell flake package or 'nix develop' so QML_IMPORT_PATH includes m3shapes"
			}
			return pkgDepResult{
				check: doctorCheck{
					Section: section,
					Name:    dep.pkg,
					Status:  missingStatus(dep.required),
					Detail:  "missing (Material 3 Expressive shapes)",
					Hint:    hint,
					Pkg:     dep.pkg,
					AUR:     dep.aur,
				},
				missing: true,
			}
		}
	}

	if !hasPacman {
		if dep.bin == "" && len(dep.binAliases) == 0 {
			// Package-manager-only library/meta package without a binary check; skip cleanly without a package DB.
			return pkgDepResult{skipped: true}
		}
		if path, ok := lookPathDepBin(dep); ok {
			return pkgDepResult{
				check: doctorCheck{
					Section: section,
					Name:    dep.pkg,
					Status:  statusOK,
					Detail:  path,
					Pkg:     dep.pkg,
					AUR:     dep.aur,
				},
			}
		}
	}

	detail := "missing"
	if dep.purpose != "" {
		detail = "missing (" + dep.purpose + ")"
	}
	if hasPacman && dep.aur {
		detail += " [AUR]"
	}
	var hint string
	if isNixOS && dep.nixHint != "" {
		hint = dep.nixHint
	}
	return pkgDepResult{
		check: doctorCheck{
			Section: section,
			Name:    dep.pkg,
			Status:  missingStatus(dep.required),
			Detail:  detail,
			Hint:    hint,
			Pkg:     dep.pkg,
			AUR:     dep.aur,
		},
		missing: true,
	}
}

func missingStatus(required bool) checkStatus {
	if required {
		return statusFail
	}
	return statusWarn
}

func runDoctor(getRuntime func() RuntimeInfo) doctorReport {
	report := doctorReport{}
	env := hostenv.Detect()

	// 1. System & Environment
	checkEnvironment(&report, env)

	qmlPaths := defaultQMLModuleSearchPaths()
	missingPacmanSet := map[string]bool{}
	missingAURSet := map[string]bool{}
	missingPMSet := map[string]bool{}
	recordDep := func(section string, deps []pkgDep) {
		for _, dep := range deps {
			res := checkPkgDep(section, dep, env, qmlPaths)
			if res.skipped {
				continue
			}
			report.Checks = append(report.Checks, res.check)
			if res.missing {
				if env.HasPacman {
					if dep.aur {
						missingAURSet[dep.pkg] = true
					} else {
						missingPacmanSet[dep.pkg] = true
					}
				} else if env.PackageManager != "" && env.PackageManager != "pacman" {
					missingPMSet[dep.pkg] = true
				}
			}
		}
	}

	// 2. Core Packages
	recordDep("Core Packages", corePkgDeps)

	// 3. Feature Packages
	recordDep("Feature Packages", featurePkgDeps)

	// 4. Fonts & Themes
	const secFonts = "Fonts & Themes"
	report.Checks = append(report.Checks, checkFonts(secFonts, report.IsNixOS)...)
	recordDep(secFonts, themePkgDeps)

	// 5. Shell & Runtime
	report.Checks = append(report.Checks, checkRuntime("Shell & Runtime", getRuntime)...)

	// 6. Dotfiles (installed components' optional_deps)
	dotfileChecks, dotfileMissingPkgs, dotfileMissingCompIDs := checkInstalledDotfiles("Dotfiles", env)
	report.Checks = append(report.Checks, dotfileChecks...)

	// Tally counts & collect install commands
	for _, c := range report.Checks {
		switch c.Status {
		case statusOK:
			report.Passed++
		case statusWarn:
			report.Warnings++
		case statusFail:
			report.Failed++
		}
	}
	if env.HasPacman {
		for _, pkg := range dotfileMissingPkgs {
			if !missingPacmanSet[pkg] && !missingAURSet[pkg] {
				missingAURSet[pkg] = true
			}
		}
	}
	for pkg := range missingPacmanSet {
		report.MissingPacman = append(report.MissingPacman, pkg)
	}
	for pkg := range missingAURSet {
		report.MissingAUR = append(report.MissingAUR, pkg)
	}
	sort.Strings(report.MissingPacman)
	sort.Strings(report.MissingAUR)
	report.InstallCommands = hostenv.FormatPacmanInstallHints(report.MissingPacman, report.MissingAUR, report.AURHelper)
	var missingPM []string
	for pkg := range missingPMSet {
		missingPM = append(missingPM, pkg)
	}
	sort.Strings(missingPM)
	if cmd := env.PackageInstallCommand(missingPM); cmd != "" {
		report.InstallCommands = append(report.InstallCommands, cmd)
	}
	if report.IsNixOS && len(dotfileMissingCompIDs) > 0 {
		report.InstallCommands = append(report.InstallCommands, hostenv.FormatNixOSComponentsSnippet(dotfileMissingCompIDs))
	}

	return report
}

func checkInstalledDotfiles(section string, env *hostenv.Snapshot) ([]doctorCheck, []string, []string) {
	state := dots.LoadState()
	if len(state.InstalledIDs) == 0 {
		return nil, nil, nil
	}
	dotsDir, _, err := dots.ResolveDotsDir("", false)
	if err != nil {
		return nil, nil, nil
	}
	manifest, err := dots.LoadManifest(dotsDir)
	if err != nil {
		return nil, nil, nil
	}
	return checkDotfileDepsWithEnv(section, state.InstalledIDs, manifest, env)
}

func checkDotfileDepsWithEnv(section string, installedIDs []string, m *dots.Manifest, env *hostenv.Snapshot) (checks []doctorCheck, missingPkgs []string, missingCompIDs []string) {
	if len(installedIDs) == 0 || m == nil {
		return nil, nil, nil
	}
	byID := make(map[string]dots.Component, len(m.Components))
	for _, c := range m.Components {
		byID[c.ID] = c
	}

	type depGroup struct {
		pkg       string
		compIDs   []string
		compNames []string
		seenComp  map[string]bool
	}
	var order []string
	groups := make(map[string]*depGroup)
	for _, id := range installedIDs {
		comp, ok := byID[id]
		if !ok || len(comp.OptionalDeps) == 0 {
			continue
		}
		compName := comp.Name
		if compName == "" {
			compName = comp.ID
		}
		for _, pkg := range comp.OptionalDeps {
			g, exists := groups[pkg]
			if !exists {
				g = &depGroup{pkg: pkg, seenComp: make(map[string]bool)}
				groups[pkg] = g
				order = append(order, pkg)
			}
			if !g.seenComp[comp.ID] {
				g.seenComp[comp.ID] = true
				g.compIDs = append(g.compIDs, comp.ID)
				g.compNames = append(g.compNames, compName)
			}
		}
	}

	missingCompSeen := make(map[string]bool)
	for _, pkg := range order {
		g := groups[pkg]
		neededBy := strings.Join(g.compNames, ", ")
		ver, installed := env.ProbeOptionalDep(pkg)
		if installed {
			detail := fmt.Sprintf("needed by %s", neededBy)
			if ver != "" {
				detail = fmt.Sprintf("%s (needed by %s)", ver, neededBy)
			}
			checks = append(checks, doctorCheck{
				Section: section,
				Name:    pkg,
				Status:  statusOK,
				Detail:  detail,
				Pkg:     pkg,
			})
		} else {
			checks = append(checks, doctorCheck{
				Section: section,
				Name:    pkg,
				Status:  statusWarn,
				Detail:  fmt.Sprintf("missing (needed by %s)", neededBy),
				Pkg:     pkg,
			})
			missingPkgs = append(missingPkgs, pkg)
			for _, compID := range g.compIDs {
				if !missingCompSeen[compID] {
					missingCompSeen[compID] = true
					missingCompIDs = append(missingCompIDs, compID)
				}
			}
		}
	}
	return checks, missingPkgs, missingCompIDs
}

func checkEnvironment(report *doctorReport, env *hostenv.Snapshot) {
	const secEnv = "System & Environment"
	if env != nil {
		report.Distro = env.Distro
		report.IsArch = env.IsArch
		report.IsNixOS = env.IsNixOS
		report.PackageManager = env.PackageManager
		report.HasPacman = env.HasPacman
		report.AURHelper = env.AURHelper
	}
	hasPacman := report.HasPacman

	if report.IsArch && hasPacman {
		report.Checks = append(report.Checks, doctorCheck{
			Section: secEnv,
			Name:    "distro",
			Status:  statusOK,
			Detail:  report.Distro,
		})
	} else if hasPacman {
		report.Checks = append(report.Checks, doctorCheck{
			Section: secEnv,
			Name:    "distro",
			Status:  statusWarn,
			Detail:  fmt.Sprintf("%s (pacman found; Arch-targeted checks active)", report.Distro),
		})
	} else {
		distroName := report.Distro
		if distroName == "" {
			if report.IsNixOS {
				distroName = "NixOS"
			} else {
				distroName = "unknown"
			}
		}
		var detail string
		switch {
		case report.IsNixOS:
			detail = fmt.Sprintf("%s (NixOS — checking PATH, QML modules, fonts, and shaders)", distroName)
		case report.PackageManager != "":
			detail = fmt.Sprintf("%s (%s detected — checking PATH, QML modules, fonts, and shaders)", distroName, report.PackageManager)
		default:
			detail = fmt.Sprintf("%s (manual install mode — no package manager detected)", distroName)
		}
		report.Checks = append(report.Checks, doctorCheck{
			Section: secEnv,
			Name:    "distro",
			Status:  statusOK,
			Detail:  detail,
		})
		if report.IsNixOS {
			if c := checkNixOSDconf(secEnv, exec.LookPath); c != nil {
				report.Checks = append(report.Checks, *c)
			}
		}
	}

	if hasPacman {
		if report.AURHelper != "" {
			report.Checks = append(report.Checks, doctorCheck{
				Section: secEnv,
				Name:    "aur-helper",
				Status:  statusOK,
				Detail:  report.AURHelper,
			})
		} else {
			report.Checks = append(report.Checks, doctorCheck{
				Section: secEnv,
				Name:    "aur-helper",
				Status:  statusWarn,
				Detail:  "neither paru nor yay found in PATH",
				Hint:    "Install paru or yay to manage AUR packages",
			})
		}
	}

	if wd := os.Getenv("WAYLAND_DISPLAY"); wd != "" {
		report.Checks = append(report.Checks, doctorCheck{
			Section: secEnv,
			Name:    "wayland",
			Status:  statusOK,
			Detail:  wd,
		})
	} else {
		report.Checks = append(report.Checks, doctorCheck{
			Section: secEnv,
			Name:    "wayland",
			Status:  statusWarn,
			Detail:  "WAYLAND_DISPLAY is not set",
		})
	}

	if his := os.Getenv("HYPRLAND_INSTANCE_SIGNATURE"); his != "" {
		report.Checks = append(report.Checks, doctorCheck{
			Section: secEnv,
			Name:    "hyprland-session",
			Status:  statusOK,
			Detail:  "active",
		})
	} else {
		report.Checks = append(report.Checks, doctorCheck{
			Section: secEnv,
			Name:    "hyprland-session",
			Status:  statusWarn,
			Detail:  "HYPRLAND_INSTANCE_SIGNATURE is not set",
		})
	}

	if rd := os.Getenv("XDG_RUNTIME_DIR"); rd != "" {
		if info, err := os.Stat(rd); err == nil && info.IsDir() {
			report.Checks = append(report.Checks, doctorCheck{
				Section: secEnv,
				Name:    "xdg-runtime-dir",
				Status:  statusOK,
				Detail:  rd,
			})
		} else {
			report.Checks = append(report.Checks, doctorCheck{
				Section: secEnv,
				Name:    "xdg-runtime-dir",
				Status:  statusFail,
				Detail:  fmt.Sprintf("%s does not exist", rd),
			})
		}
	} else {
		report.Checks = append(report.Checks, doctorCheck{
			Section: secEnv,
			Name:    "xdg-runtime-dir",
			Status:  statusWarn,
			Detail:  "XDG_RUNTIME_DIR not set (falling back to /tmp)",
		})
	}

	if inInput, err := isInGroup("input"); err == nil {
		if inInput {
			report.Checks = append(report.Checks, doctorCheck{
				Section: secEnv,
				Name:    "input-group",
				Status:  statusOK,
				Detail:  "user is in 'input' group",
			})
		} else {
			hint := "Run: sudo usermod -aG input $USER (then re-login)"
			if report.IsNixOS {
				hint = `Add your user to 'input' group in NixOS config: users.users.<name>.extraGroups = [ "input" ];`
			}
			report.Checks = append(report.Checks, doctorCheck{
				Section: secEnv,
				Name:    "input-group",
				Status:  statusWarn,
				Detail:  "user is not in 'input' group (needed for hardware Caps/Num lock LED events)",
				Hint:    hint,
			})
		}
	}
}

func checkFonts(section string, isNixOS bool) []doctorCheck {
	fontFamilies := map[string]bool{}
	hasFcList := false
	if _, err := exec.LookPath("fc-list"); err == nil {
		hasFcList = true
		if out, err := exec.Command("fc-list", ":", "family").Output(); err == nil {
			fontFamilies = parseFontFamilies(string(out))
		}
	}

	const nixFontHint = "Enable programs.matus-shell.fonts.enable = true; in your NixOS / Home Manager config"

	var checks []doctorCheck
	checkFont := func(family string, required bool, hint string) {
		if isNixOS {
			hint = nixFontHint
		}
		if !hasFcList {
			checks = append(checks, doctorCheck{
				Section: section,
				Name:    family,
				Status:  missingStatus(required),
				Detail:  "fc-list not found (install fontconfig to verify)",
				Hint:    hint,
			})
			return
		}
		if fontFamilies[strings.ToLower(family)] {
			checks = append(checks, doctorCheck{
				Section: section,
				Name:    family,
				Status:  statusOK,
				Detail:  "font installed",
			})
			return
		}
		checks = append(checks, doctorCheck{
			Section: section,
			Name:    family,
			Status:  missingStatus(required),
			Detail:  "font not found in fontconfig",
			Hint:    hint,
		})
	}

	checkFont("Google Sans Flex", true, "Install matus-shell-git (bundles font in /usr/share/fonts/matus/) or copy quickshell/assets/fonts/GoogleSansFlex.ttf to ~/.local/share/fonts/ and run fc-cache -f")
	checkFont("Material Symbols Rounded", true, "Install ttf-material-symbols-variable (AUR) or pkgs.material-symbols (Nix) and run fc-cache -f")
	checkFont("JetBrainsMono Nerd Font", false, "Install ttf-jetbrains-mono-nerd (Arch) or pkgs.nerd-fonts.jetbrains-mono (Nix) and run fc-cache -f")
	checkFont("Noto Color Emoji", false, "Install noto-fonts-emoji (Arch) or pkgs.noto-fonts-color-emoji (Nix) and run fc-cache -f")
	checkFont("Titan One", false, "Optional clock font — copy quickshell/assets/fonts/TitanOne-Regular.ttf to ~/.local/share/fonts/ and run fc-cache -f")
	return checks
}

func checkRuntime(section string, getRuntime func() RuntimeInfo) []doctorCheck {
	var checks []doctorCheck
	var rt RuntimeInfo
	if getRuntime != nil {
		rt = getRuntime()
	}
	target := rt.QSTargetArgs
	var shellDir string
	shellPath := resolveShellQMLPath(target)
	if shellPath != "" {
		shellDir = filepath.Dir(shellPath)
		checks = append(checks, doctorCheck{
			Section: section,
			Name:    "shell.qml",
			Status:  statusOK,
			Detail:  shellPath,
		})
	} else if len(target) == 2 && target[0] == "-p" {
		checks = append(checks, doctorCheck{
			Section: section,
			Name:    "shell.qml",
			Status:  statusFail,
			Detail:  fmt.Sprintf("not found at %s", target[1]),
		})
	} else {
		checks = append(checks, doctorCheck{
			Section: section,
			Name:    "shell.qml",
			Status:  statusWarn,
			Detail:  fmt.Sprintf("fallback target %s (no local shell.qml found)", strings.Join(target, " ")),
		})
	}

	if shellDir != "" {
		checks = append(checks, checkCompiledShaders(section, shellDir))
	}

	if rt.Running {
		sockPath := rt.SocketPath
		conn, err := net.DialTimeout("unix", sockPath, 1*time.Second)
		if err == nil {
			_ = conn.Close()
			checks = append(checks, doctorCheck{
				Section: section,
				Name:    "matus-daemon",
				Status:  statusOK,
				Detail:  fmt.Sprintf("running (PID %d, socket %s)", rt.PID, sockPath),
			})
		} else {
			checks = append(checks, doctorCheck{
				Section: section,
				Name:    "matus-daemon",
				Status:  statusWarn,
				Detail:  fmt.Sprintf("PID %d alive, but socket %s unreachable", rt.PID, sockPath),
				Hint:    "Run 'matus restart' to recover the daemon",
			})
		}
	} else {
		checks = append(checks, doctorCheck{
			Section: section,
			Name:    "matus-daemon",
			Status:  statusWarn,
			Detail:  "not running",
			Hint:    "Start with 'matus run -d'",
		})
	}

	return checks
}

func resolveShellQMLPath(target []string) string {
	if envDir := strings.TrimSpace(os.Getenv("MATUS_SHELL_DIR")); envDir != "" {
		shellPath := envDir
		if !strings.HasSuffix(shellPath, ".qml") {
			shellPath = filepath.Join(shellPath, "shell.qml")
		}
		if _, err := os.Stat(shellPath); err == nil {
			return shellPath
		}
	}
	if len(target) != 2 {
		return ""
	}
	if target[0] == "-p" {
		if _, err := os.Stat(target[1]); err == nil {
			return target[1]
		}
		return ""
	}
	if target[0] == "-c" {
		if cfgDir, err := os.UserConfigDir(); err == nil {
			p := filepath.Join(cfgDir, "quickshell", target[1], "shell.qml")
			if _, err := os.Stat(p); err == nil {
				return p
			}
		}
		p := filepath.Join("/etc/xdg/quickshell", target[1], "shell.qml")
		if _, err := os.Stat(p); err == nil {
			return p
		}
	}
	return ""
}

func checkCompiledShaders(section, shellDir string) doctorCheck {
	fragDir := filepath.Join(shellDir, "Shaders", "frag")
	qsbDir := filepath.Join(shellDir, "Shaders", "qsb")

	entries, err := os.ReadDir(fragDir)
	if err != nil {
		return doctorCheck{
			Section: section,
			Name:    "shaders",
			Status:  statusWarn,
			Detail:  fmt.Sprintf("shader source dir not readable (%s)", fragDir),
		}
	}

	total := 0
	var missing []string
	for _, e := range entries {
		if e.IsDir() || !strings.HasSuffix(e.Name(), ".frag") {
			continue
		}
		total++
		qsbPath := filepath.Join(qsbDir, e.Name()+".qsb")
		if _, err := os.Stat(qsbPath); err != nil {
			missing = append(missing, e.Name())
		}
	}

	if len(missing) == 0 {
		return doctorCheck{
			Section: section,
			Name:    "shaders",
			Status:  statusOK,
			Detail:  fmt.Sprintf("%d/%d compiled", total, total),
		}
	}

	sort.Strings(missing)
	return doctorCheck{
		Section: section,
		Name:    "shaders",
		Status:  statusFail,
		Detail:  fmt.Sprintf("missing %d/%d compiled .frag.qsb (%s)", len(missing), total, strings.Join(missing, ", ")),
		Hint:    "Run 'make build' or './scripts/internal/compile-shaders.sh'",
	}
}

func formatDoctorDistroLabel(report doctorReport) string {
	if report.IsArch && report.HasPacman {
		return "Arch Linux"
	}
	if report.Distro != "" {
		return report.Distro
	}
	if report.IsNixOS {
		return "NixOS"
	}
	return "non-Arch"
}

func printDoctorReport(report doctorReport, version string) {
	distroLabel := formatDoctorDistroLabel(report)
	fmt.Printf("matus doctor (v%s — %s)\n", version, distroLabel)

	currentSection := ""
	for _, c := range report.Checks {
		if c.Section != currentSection {
			currentSection = c.Section
			fmt.Printf("\n%s\n", currentSection)
		}
		var badge string
		switch c.Status {
		case statusOK:
			badge = "[ OK ]"
		case statusWarn:
			badge = "[WARN]"
		case statusFail:
			badge = "[FAIL]"
		}
		if c.Detail != "" {
			fmt.Printf("  %s %-30s %s\n", badge, c.Name, c.Detail)
		} else {
			fmt.Printf("  %s %s\n", badge, c.Name)
		}
		if c.Hint != "" {
			fmt.Printf("         -> %s\n", c.Hint)
		}
	}

	fmt.Printf("\nSummary: %d ok, %d warn, %d fail\n", report.Passed, report.Warnings, report.Failed)

	if len(report.InstallCommands) > 0 {
		fmt.Println("\nTo install missing packages:")
		for _, cmd := range report.InstallCommands {
			fmt.Printf("  %s\n", cmd)
		}
	}
}
