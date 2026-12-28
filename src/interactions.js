// טיפול בלחיצות ובפקודות. משותף ל-Vercel ולהרצה במחשב.
import { MessageFlags, TextInputStyle } from 'discord.js';
import { askBlocky, COMMANDS } from './commands.js';
import { handleListForm, handleTicketButton, modal } from './tickets.js';

const commands = new Map(COMMANDS.map((command) => [command.data.name, command]));

async function route(interaction) {
  if (interaction.isChatInputCommand()) return commands.get(interaction.commandName)?.run(interaction);
  if (interaction.isButton()) {
    if (interaction.customId === 'ask:open') {
      return interaction.showModal(modal('ask:form', 'שואלים את בלוקי', 'מה השאלה?', { style: TextInputStyle.Short, max: 300 }));
    }
    return handleTicketButton(interaction);
  }
  if (interaction.isModalSubmit()) {
    if (interaction.customId === 'ticket:list') return handleListForm(interaction);
    if (interaction.customId === 'ask:form') {
      await interaction.deferReply();
      return interaction.editReply(await askBlocky(interaction.guild, interaction.fields.getTextInputValue('text')));
    }
  }
}

export async function handleInteraction(interaction) {
  if (!interaction.inCachedGuild()) return;
  try {
    await route(interaction);
  } catch (error) {
    console.error(error);
    const message = { content: '❌ משהו השתבש. אפשר לנסות שוב, ואם זה ממשיך לפנות לצוות.', flags: MessageFlags.Ephemeral };
    await (interaction.deferred || interaction.replied ? interaction.followUp(message) : interaction.reply(message)).catch(console.error);
  }
}
