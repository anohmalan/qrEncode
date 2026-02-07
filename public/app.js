async function loadFiles() {
  const files = await fetch('/files', {
    method: 'GET',
    credentials: 'include',
    cache: 'no-store'
  }).then(r => r.json()).catch(() => []);

  const ul = document.querySelector('#files');
  ul.innerHTML = '';
  ul.style.display = 'block';

  if (files.length === 0) {
    ul.style.display = 'contents';
    ul.innerHTML = 'Liste vide!';
    return;
  }

  for (const f of files) {
    const li = document.createElement('li');

    const locked = (f.private && !f.mine);

    li.innerHTML = `
      <p style="color: gray;">${f.timestamp}</p>
      <a href="/files/${f.uuid}">${f.name}</a>
    `;

    // Icône verrou
    if (locked) {
      li.innerHTML += ' 🔒';
    } else if (f.private) {
      li.innerHTML += ' 🔓';
    }

    // Accès fichier privé
    li.querySelector('a').onclick = function (e) {
      if (locked) {
        e.preventDefault();
        const password = prompt('Password?');
        if (password !== null) {
          window.location = `${e.target.href}?pass=${password}`;
        }
      }
    };

    // ACTIONS PROPRIÉTAIRE
    if (f.mine) {
      li.style.listStyleType = 'disclosure-closed';

      li.innerHTML += `
        <button class="edit">✏️</button>
        <button class="delete">🗑</button>
      `;

      // MODIFIER (PATCH)
      li.querySelector('.edit').onclick = async () => {
        const newPass = prompt("Nouveau mot de passe (vide = public)");
        if (newPass === null) return;

        await fetch(`/files/${f.uuid}`, {
          method: 'PATCH',
          body: newPass,
          credentials: 'include'
        });

        // 🔄 RECHARGEMENT COMPLET
        location.reload();
      };

      // SUPPRIMER (DELETE)
      li.querySelector('.delete').onclick = async () => {
        if (!confirm("Supprimer ce fichier ?")) return;

        await fetch(`/files/${f.uuid}`, {
          method: 'DELETE',
          credentials: 'include'
        });

        // 🔄 RECHARGEMENT COMPLET
        location.reload();
      };
    }

    ul.appendChild(li);
  }
}

async function viewFile(uuid) {
  window.open(`/files/${uuid}`)
}

async function deleteFile(uuid) {
  if (!confirm("Supprimer ce fichier ?")) return

  await fetch(`/files/${uuid}`, {
    method: "DELETE"
  })

  loadFiles()
}

document.getElementById("uploadForm").onsubmit = async e => {
  e.preventDefault()
  const formData = new FormData(e.target)

  await fetch("/files", {
    method: "POST",
    body: formData
  })

  e.target.reset()
  loadFiles()
}

loadFiles()
