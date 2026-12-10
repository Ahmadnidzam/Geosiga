import type { Plugin } from "@opencode-ai/plugin"

// SETUP-03: reminds the model to log changes in plan/PM when the working
// tree has changes outside plan/PM but CHANGELOG.md was not touched.
// It only adds a system-prompt note; it never edits files itself.

const MAX_LISTED = 10

export const PengingatPM: Plugin = async ({ $, directory }) => {
  const unloggedChanges = async (): Promise<string[]> => {
    const out = await $`git status --porcelain`.cwd(directory).quiet().nothrow().text()
    const paths = out
      .split("\n")
      .map((line) => line.slice(3).trim().replace(/^"|"$/g, ""))
      .filter((path) => path.length > 0)
    if (paths.includes("plan/PM/CHANGELOG.md")) return []
    return paths.filter((path) => !path.startsWith("plan/PM/"))
  }

  return {
    "experimental.chat.system.transform": async (_input, output) => {
      try {
        const changed = await unloggedChanges()
        if (changed.length === 0) return
        const listed = changed.slice(0, MAX_LISTED).join(", ")
        const more = changed.length > MAX_LISTED ? ` (+${changed.length - MAX_LISTED} lainnya)` : ""
        output.system.push(
          `Pengingat PM GEOSIGA: ada perubahan yang belum tercatat di plan/PM/CHANGELOG.md: ${listed}${more}. ` +
            "Sebelum mengakhiri giliran: tambahkan entri CHANGELOG dengan ID butir backlog, perbarui status di " +
            "plan/PM/BACKLOG.md, dan sebut ID butir di pesan commit. Ikuti aturan kerahasiaan di AGENTS.md.",
        )
      } catch {
        // Never block the chat because of a reminder failure.
      }
    },
  }
}
