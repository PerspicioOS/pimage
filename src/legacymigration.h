#pragma once

// Continuidade com o Iris (nome do PImage até a versão 0.1.1). O Iris não guardava configurações
// nem histórico; só as associações de arquivos do usuário apontam para o nome antigo.
namespace LegacyMigration {
    // Associações de arquivos do usuário (mimeapps.list): troca o atalho antigo pelo novo, sem
    // mexer em mais nada no arquivo. Não faz nada se o antigo não aparecer.
    void fileAssociations();
}
